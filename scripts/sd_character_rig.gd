class_name SDCharacterRig
extends Node3D

# Stylized Anime/GetAmped 3D Fighter Rig powered by base_fighter.glb (53-bone Skeleton3D + 46-clip AnimationPlayer)
# with Cel-Shading + Ink Outline shader overrides, universal VRoid/Mixamo/Tripo3D bone alias socket mapping,
# and automatic fallback to procedural primitives if the .glb asset is missing.

const TOON_SHADER := preload("res://shaders/toon_character.gdshader")
const OUTLINE_SHADER := preload("res://shaders/toon_outline.gdshader")
const RIG_DISPATCHER := preload("res://scripts/rig/rig_dispatcher.gd")
const RIG_BUILDER := preload("res://scripts/rig/rig_mesh_builder.gd")
const HERO_COLOR_SCRIPT := preload("res://scripts/rig/hero_color_script.gd")
const MOTION_CHOREOGRAPHER := preload("res://scripts/rig/combat_motion_choreographer.gd")
const HERO_GIMMICK_RIG := preload("res://scripts/rig/hero_gimmick_rig.gd")
const CUSTOM_LAB := preload("res://scripts/custom_fighter_lab.gd")
const BODY_MORPH := preload("res://scripts/body_morph_data.gd")
const EMOTE_ANIMATOR := preload("res://scripts/rig/emote_animator.gd")
const MODULAR_ASSEMBLER := preload("res://scripts/rig/modular_avatar_assembler.gd")
const BASE_MODEL_PATH := "res://assets/models/base_fighter.glb"
const UAL2_GLB_PATH := "res://assets/models/animations/combat_ual2.glb"
const MIXAMO_CORE_GLB_PATH := "res://assets/models/animations/mixamo/mixamo_core_combat.glb"
const MIXAMO_CAPOEIRA_GLB_PATH := "res://assets/models/animations/mixamo/mixamo_capoeira.glb"
const MIXAMO_AA_GLB_PATH := "res://assets/models/animations/mixamo/mixamo_action_adventure.glb"
const MIXAMO_CORE_LOOP_CLIPS: PackedStringArray = ["Fighting_Idle", "Bouncing_Fight_Idle"]
const MIXAMO_CAPOEIRA_LOOP_CLIPS: PackedStringArray = [
	"ginga_variation_1", "ginga_variation_2", "ginga_variation_3",
	"ginga_forward", "ginga_backward", "ginga_sideways_1", "ginga_sideways_2",
]
const MIXAMO_FLOOR_CLIPS: PackedStringArray = [
	"mixamo/Knocked_Down", "mixamo/Falling_Back_Death", "mixamo/Flying_Back_Death",
	"mixamo/Sweep_Fall", "mixamo/Getting_Up", "mixamo/Kip_Up",
	"mixamo_action_adventure/falling_to_roll",
]
const CLOTH_PAINTERLY_AO_PATH := "res://assets/textures/char/cloth_painterly_ao.png"

var body_pivot: Node3D
var torso_pivot: Node3D
var head_pivot: Node3D
var left_arm_pivot: Node3D
var right_arm_pivot: Node3D
var left_elbow_pivot: Node3D
var right_elbow_pivot: Node3D
var left_leg_pivot: Node3D
var right_leg_pivot: Node3D
var left_knee_pivot: Node3D
var right_knee_pivot: Node3D
var left_hand_attach: Node3D
var right_hand_attach: Node3D
var left_foot_attach: Node3D
var right_foot_attach: Node3D
var accessory_head_attach: Node3D
var accessory_back_attach: Node3D
var accessory_torso_attach: Node3D
var style_ornament_root: Node3D
var awakening_rig_root: Node3D

const ATTACK_C3_IDS := ["c4", "c5", "c_chase"]
const ATTACK_UPPER_IDS := ["x2", "cx_branch", "charge_break"]
const ATTACK_HEAVY_SWEEP_IDS := ["x1"]
const ATTACK_HEAVY_SLAM_IDS := ["x3"]
const ATTACK_KICK_IDS := ["c3", "c4", "c5", "d_x", "air_c", "air_x", "x2", "x3", "a_s_yata", "z_dragon_kick", "a_s_leesin_q2", "j_z_tempest"]
const ATTACK_KICK_SPECIAL_IDS := ["a_s_yata", "z_dragon_kick"]
const ATTACK_THRUST_IDS := ["a_s_fireball", "a_s_pistol", "a_b_bazooka", "a_s_meigo", "a_b_eruption", "a_b_rasengan", "a_b_chidori", "z_final_spark", "a_b_laser", "a_s_kaido_bolo"]
const SWORD_ARCHETYPES := ["sword", "dual_sword", "heavy"]

# Universal bone alias candidates (Quaternius / Godot Humanoid / VRoid / Mixamo / Tripo3D drop-in ready)
const HEAD_BONE_CANDIDATES: PackedStringArray = [
	"DEF-head", "Head", "J_Bip_C_Head", "mixamorig_Head", "mixamorig:Head", "DEF-neck", "mixamorig_Neck", "mixamorig:Neck", "head",
]
const CHEST_BONE_CANDIDATES: PackedStringArray = [
	"DEF-spine.003", "UpperChest", "Chest", "J_Bip_C_UpperChest", "J_Bip_C_Chest", "mixamorig_Spine2", "mixamorig:Spine2", "spine.003",
]
const HIPS_BONE_CANDIDATES: PackedStringArray = [
	"DEF-hips", "Hips", "J_Bip_C_Hips", "mixamorig_Hips", "mixamorig:Hips", "hips",
]
const RIGHT_HAND_BONE_CANDIDATES: PackedStringArray = [
	"DEF-hand.R", "RightHand", "J_Bip_R_Hand", "mixamorig_RightHand", "mixamorig:RightHand", "hand.R",
]
const LEFT_HAND_BONE_CANDIDATES: PackedStringArray = [
	"DEF-hand.L", "LeftHand", "J_Bip_L_Hand", "mixamorig_LeftHand", "mixamorig:LeftHand", "hand.L",
]
const RIGHT_FOOT_BONE_CANDIDATES: PackedStringArray = [
	"DEF-foot.R", "RightFoot", "J_Bip_R_Foot", "mixamorig_RightFoot", "mixamorig:RightFoot", "foot.R",
]
const LEFT_FOOT_BONE_CANDIDATES: PackedStringArray = [
	"DEF-foot.L", "LeftFoot", "J_Bip_L_Foot", "mixamorig_LeftFoot", "mixamorig:LeftFoot", "foot.L",
]
const RIGHT_FOREARM_BONE_CANDIDATES: PackedStringArray = [
	"DEF-forearm.R", "RightLowerArm", "J_Bip_R_LowerArm", "mixamorig_RightForeArm", "mixamorig:RightForeArm", "forearm.R",
]
const LEFT_FOREARM_BONE_CANDIDATES: PackedStringArray = [
	"DEF-forearm.L", "LeftLowerArm", "J_Bip_L_LowerArm", "mixamorig_LeftForeArm", "mixamorig:LeftForeArm", "forearm.L",
]
const RIGHT_SHIN_BONE_CANDIDATES: PackedStringArray = [
	"DEF-shin.R", "RightLowerLeg", "J_Bip_R_LowerLeg", "mixamorig_RightLeg", "mixamorig:RightLeg", "shin.R",
]
const LEFT_SHIN_BONE_CANDIDATES: PackedStringArray = [
	"DEF-shin.L", "LeftLowerLeg", "J_Bip_L_LowerLeg", "mixamorig_LeftLeg", "mixamorig:LeftLeg", "shin.L",
]
const RIGHT_TOE_BONE_CANDIDATES: PackedStringArray = [
	"DEF-toe.R", "RightToes", "J_Bip_R_ToeBase", "mixamorig_RightToeBase", "mixamorig:RightToeBase", "toe.R",
]
const LEFT_TOE_BONE_CANDIDATES: PackedStringArray = [
	"DEF-toe.L", "LeftToes", "J_Bip_L_ToeBase", "mixamorig_LeftToeBase", "mixamorig:LeftToeBase", "toe.L",
]
const LOOPING_CLIP_NAMES: PackedStringArray = [
	"Idle", "Sword_Idle", "Jog_Fwd", "Walk", "Sprint", "Jump", "Crouch_Idle", "Spell_Simple_Idle", "Pistol_Idle",
]
const UAL2_LOOP_CLIPS: PackedStringArray = [
	"NinjaJump_Idle", "Idle_FoldArms", "Idle_No", "Idle_Shield", "Slide", "Sword_Block", "Walk_Carry", "TreeChopping", "Zombie_Idle", "Zombie_Walk_Fwd",
]
const ANIM_IDLE_AIR: PackedStringArray = ["ual2/NinjaJump_Idle", "Jump", "Idle"]
const ANIM_IDLE_SWORD: PackedStringArray = ["Sword_Idle", "Idle"]
const ANIM_IDLE_DEFAULT: PackedStringArray = ["Idle"]
const ANIM_JUMP_START: PackedStringArray = ["ual2/NinjaJump_Start", "Jump_Start", "Jump"]
const ANIM_MOVE_GND: PackedStringArray = ["Jog_Fwd", "Walk", "Sprint"]
const ANIM_DASH_AIR: PackedStringArray = ["ual2/NinjaJump_Idle", "Jump", "Sprint"]
const ANIM_DASH_GND: PackedStringArray = ["Sprint", "Jog_Fwd"]
const ANIM_BRAKE: PackedStringArray = ["ual2/NinjaJump_Land", "Jump_Land", "Crouch_Idle", "Idle"]
const ANIM_GUARD: PackedStringArray = ["ual2/Sword_Block", "Crouch_Idle", "Spell_Simple_Enter", "Idle"]
const ANIM_STUN: PackedStringArray = ["Hit_Chest", "Hit_Head", "kk/Hit_A"]
const ANIM_DOWN: PackedStringArray = ["Death01", "Hit_Head"]
const ANIM_CHARGE: PackedStringArray = ["Spell_Simple_Enter", "Crouch_Idle", "Idle"]
const ANIM_GRAB: PackedStringArray = ["PickUp_Table", "Punch_Cross", "Idle"]
const ANIM_THROW: PackedStringArray = ["ual2/OverhandThrow", "Punch_Cross", "PickUp_Table", "Punch_Jab"]
const ANIM_ROLL: PackedStringArray = ["ual2/LayToIdle", "Roll", "Crouch_Fwd"]
const ANIM_AIM: PackedStringArray = ["Spell_Simple_Idle", "Pistol_Aim_Neutral", "Idle"]
const ANIM_ATK_THRUST: PackedStringArray = ["ual2/OverhandThrow", "Spell_Simple_Shoot", "Punch_Cross"]
const ANIM_ATK_SWORD: PackedStringArray = ["ual2/Sword_Regular_A", "ual2/Sword_Regular_B", "Sword_Attack", "Punch_Cross"]
const ANIM_ATK_JAB: PackedStringArray = ["Punch_Jab", "ual2/Melee_Hook", "Punch_Cross"]
const ANIM_ATK_CROSS: PackedStringArray = ["ual2/Melee_Hook", "Punch_Cross", "Punch_Jab"]

static var _base_glb_scene: PackedScene = null
static var _base_glb_checked: bool = false
static var _base_loops_configured: bool = false
static var _shared_ual2_library: AnimationLibrary = null
static var _shared_ual2_checked: bool = false
static var _shared_mixamo_core_library: AnimationLibrary = null
static var _shared_mixamo_core_checked: bool = false
static var _shared_mixamo_capoeira_library: AnimationLibrary = null
static var _shared_mixamo_capoeira_checked: bool = false
static var _shared_outline_mat: ShaderMaterial = null
static var _rig_prim_cache: Dictionary = {}
static var _rig_static_mat_cache: Dictionary = {}

var _primary_mat: ShaderMaterial
var _secondary_mat: ShaderMaterial
var _skin_mat: ShaderMaterial
var _hair_mat: ShaderMaterial
var _inner_mat: ShaderMaterial
var _pants_mat: ShaderMaterial
var _glove_mat: ShaderMaterial
var _shoe_mat: ShaderMaterial
var _visor_mat: StandardMaterial3D
var _iris_mat: StandardMaterial3D
var _outline_mat: ShaderMaterial
var _primary_outline_mat: ShaderMaterial
var _toon_mats: Array[ShaderMaterial] = []

var _use_glb_model: bool = false
var _glb_root: Node3D = null
static var _segmented_mesh_cache: Dictionary = {}
static var _external_glb_scene_cache: Dictionary = {}
var _external_model_path: String = ""
var _is_vroid_or_external_mesh: bool = false
var _skeleton: Skeleton3D = null
var _limb_pair_cache_skel: Skeleton3D = null
var _limb_pair_bone_idx: Dictionary = {}
var _anim_player: AnimationPlayer = null
var _head_bone_attach: BoneAttachment3D = null
var _chest_bone_attach: BoneAttachment3D = null
var _hips_bone_attach: BoneAttachment3D = null
var _right_hand_bone_attach: BoneAttachment3D = null
var _left_hand_bone_attach: BoneAttachment3D = null
var _right_foot_bone_attach: BoneAttachment3D = null
var _left_foot_bone_attach: BoneAttachment3D = null
var _choreographer: MOTION_CHOREOGRAPHER = null
var _cached_weapon_tip_z: float = 0.24
var _cached_left_weapon_tip_z: float = 0.24
var _current_anim: String = ""
var _prev_attack_id: String = ""
var _was_airborne: bool = false
var _was_mixamo_clip_active: bool = false
var _landing_timer: float = 0.0
var _downed_elapsed: float = 0.0
const LANDING_CUSHION_DURATION := 0.22

var _anim_time: float = 0.0
var _hit_flash_timer: float = 0.0
var _hit_reaction_timer: float = 0.0
var _hit_reaction_duration: float = 0.0
var _hit_reaction_kind: String = ""
var _hit_reaction_dir: Vector3 = Vector3(0.0, 0.0, -1.0)
var _hit_reaction_intensity: float = 1.0
var _hit_reaction_restart: bool = false
var _bound_compress_ratio: float = 0.0
var _hit_state_id: int = 0
var _active_move_id: String = ""
var _prev_move_id: String = ""
var _prev_attack_phase: String = ""
var _prev_state: int = 0
var _awakening_form: String = ""
var _awakening_chains: Array = []
var _awakening_orbiters: Array = []
var _awakening_anim_parts: Dictionary = {}
var _awakening_custom_animate: Callable = Callable()
var _awakening_hover_y: float = 0.0
var _awakening_hide_human: bool = false
var _awakening_replace_human: bool = false
var _awakening_rig_scale: float = 1.0
var _awakening_fx_mats: Array[ShaderMaterial] = []
var _saved_style_id: CharacterStyleData.StyleId = CharacterStyleData.StyleId.BRAWLER
var _saved_style_cfg: Dictionary = {}
var _anim_clip_cache: Dictionary = {}
var _built_ornament_style_id: int = -999
var _ornament_is_glb: bool = false
var _accessory_pool: Dictionary = {}
var _active_acc_key: String = ""
var _active_acc_id: int = -1
var _face_patch_mesh_inst: MeshInstance3D = null
var _cur_face_expr: String = "neutral"
var _custom_neutral_face_path: String = ""
var _awakening_pool: Dictionary = {}
var _active_awk_key: String = ""
var _custom_modular_active: bool = false
var _custom_modular_cfg: Dictionary = {}
var _body_morph_id: String = ""
var _body_weapon_id: String = "bare_fist"
var _base_skeleton: Skeleton3D = null
var _base_anim_player: AnimationPlayer = null
var _modular_assembler: ModularAvatarAssembler = null
var _modular_v3_active: bool = false
var _modular_toon_mats: Array[ShaderMaterial] = []
var _base_socket_xforms: Dictionary = {}
var _custom_body_vec: Vector3 = Vector3.ONE
var _custom_bone_scales: Dictionary = {}
var _custom_wants_hair: bool = true
var _custom_weapon_archetype: String = "fist"
var _hero_gimmick_rig: HeroGimmickRig = null
var _fighter_owner: Node = null
var _invincible_alpha_last: float = 1.0
var _last_synced_fighter_hit_kind: String = ""
var _last_synced_fighter_hit_seq: int = -1
var _floor_foot_bone_ids: PackedInt32Array = PackedInt32Array()
# Wave 27 (#7 Rig/Motion): ground-contact leg solver (planted feet / kneel knee contact / low sweep height)
# and contact-fit lunge (strike limb reaches the victim's actual hit-zone surface, never penetrates or air-whiffs).
const LEG_IK_NONE := 0
const LEG_IK_PLANT := 1
const LEG_IK_KNEEL := 2
const LEG_IK_HEIGHT := 3
var _leg_ik_bones: PackedInt32Array = PackedInt32Array()
var _leg_ik_bound_skel: Skeleton3D = null
var _plant_ankle_dy_sk: float = 0.10
var _applied_fit_z: float = 0.0
var _applied_kneel_dy: float = 0.0
var _fit_hold_z: float = 0.0
var _contact_fit_active: bool = false
var _contact_fit_point: Vector3 = Vector3.ZERO
var _contact_fit_surface: float = 0.12
var _contact_fit_limb: String = ""
var _contact_victim_origin: Vector3 = Vector3.ZERO
var _contact_min_torso_sep: float = 0.0
var last_contact_fit_shift: float = 0.0
var last_contact_gap: float = -1.0
var _gimmick_bone_arm_r: int = -1
var _gimmick_bone_arm_l: int = -1
var _gimmick_bone_hip_r: int = -1
var _gimmick_bone_head: int = -1
var _gimmick_telemetry: Dictionary = {
	"active_rubber_stretch_len": 0.0,
	"active_rubber_limb": "right_arm",
	"active_gear3_inflate": false,
	"active_gear2_steam": false,
	"active_zed_shadow_pos": Vector3.ZERO,
	"active_zed_shadow_facing": Vector3(0.0, 0.0, 1.0),
	"active_zed_shadow_timer": 0.0,
	"active_zed_shadow_attack_timer": 0.0,
	"active_law_room_pos": Vector3.ZERO,
	"active_law_room_radius": 5.2,
	"active_law_room_timer": 0.0,
	"active_leesin_mark_target_pos": Vector3.ZERO,
	"active_leesin_mark_timer": 0.0,
}
var _gimmick_preview: Dictionary = {}

func _init() -> void:
	name = "SDCharacterRig"

func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		for key in _accessory_pool.keys():
			var entry: Dictionary = _accessory_pool[key]
			var s_dict: Dictionary = entry.get("sockets", {})
			for sname in s_dict.keys():
				var arr: Array = s_dict[sname]
				for n in arr:
					if is_instance_valid(n) and (n as Node).get_parent() == null:
						(n as Node).free()
		_accessory_pool.clear()
		for akey in _awakening_pool.keys():
			var aentry: Dictionary = _awakening_pool[akey]
			var nodes: Array = aentry.get("nodes", [])
			for an in nodes:
				if is_instance_valid(an) and (an as Node).get_parent() == null:
					(an as Node).free()
		_awakening_pool.clear()

func is_using_glb() -> bool:
	return _use_glb_model

func is_external_character_model() -> bool:
	return _is_vroid_or_external_mesh

func set_external_model_path(glb_path: String) -> void:
	_external_model_path = glb_path

func get_skeleton() -> Skeleton3D:
	return _skeleton

func get_animation_player() -> AnimationPlayer:
	return _anim_player

func is_modular_v3_active() -> bool:
	return _modular_v3_active

func get_modular_assembler() -> ModularAvatarAssembler:
	return _modular_assembler


func apply_modular_v2_loadout(config: Dictionary) -> Dictionary:
	if body_pivot == null:
		build()
	if not is_instance_valid(_modular_assembler) or _modular_assembler.get_parent() != body_pivot:
		_modular_assembler = MODULAR_ASSEMBLER.new()
		_modular_assembler.name = "ModularAvatarV3"
		body_pivot.add_child(_modular_assembler)
	if _modular_v3_active and _base_skeleton != null:
		_rebind_bone_attachments_to_skeleton(_base_skeleton, false)
	var run_cfg := config.duplicate(true)
	run_cfg["remap_to_def"] = true
	run_cfg["mount_animations"] = true
	if not run_cfg.has("apply_toon"):
		run_cfg["apply_toon"] = true
	var asm_res: Dictionary = _modular_assembler.assemble_modular_v2(run_cfg)
	if not bool(asm_res.get("ok", false)):
		return asm_res
	var mod_skel: Skeleton3D = _modular_assembler.get_skeleton()
	var mod_ap: AnimationPlayer = _modular_assembler.get_animation_player()
	_modular_v3_active = true
	if _glb_root != null:
		_glb_root.visible = false
	if _face_patch_mesh_inst != null:
		_face_patch_mesh_inst.visible = false
	if style_ornament_root != null:
		style_ornament_root.visible = false
	_modular_assembler.visible = (not _awakening_hide_human and not _awakening_replace_human)
	_skeleton = mod_skel
	_anim_player = mod_ap
	_modular_toon_mats = _modular_assembler.get_active_toon_materials()
	_rebind_bone_attachments_to_skeleton(_skeleton, true)
	_refresh_bound_skeleton_caches()
	_sync_bone_attachments()
	return asm_res


func set_unified_outfit(outfit_id: String) -> void:
	if not is_instance_valid(_modular_assembler):
		return
	var prev_skel := _skeleton
	if _modular_assembler.has_method("set_unified_outfit"):
		_modular_assembler.call("set_unified_outfit", outfit_id)
	var mod_skel: Skeleton3D = _modular_assembler.get_skeleton()
	var mod_ap: AnimationPlayer = _modular_assembler.get_animation_player()
	if mod_skel != null and mod_skel != prev_skel:
		_skeleton = mod_skel
		_anim_player = mod_ap
		_modular_toon_mats = _modular_assembler.get_active_toon_materials()
		_rebind_bone_attachments_to_skeleton(_skeleton, true)
		_refresh_bound_skeleton_caches()
		_sync_bone_attachments()


func set_face_preset(idx: int) -> void:
	if is_instance_valid(_modular_assembler) and _modular_assembler.has_method("set_face_preset"):
		_modular_assembler.call("set_face_preset", idx)

func build() -> void:
	if body_pivot != null:
		return

	if _shared_outline_mat == null:
		_shared_outline_mat = ShaderMaterial.new()
		_shared_outline_mat.shader = OUTLINE_SHADER
		_shared_outline_mat.set_shader_parameter("outline_color", Color(0.05, 0.04, 0.09, 1.0))
		_shared_outline_mat.set_shader_parameter("skin_outline_color", Color(0.14, 0.07, 0.08, 1.0))
		_shared_outline_mat.set_shader_parameter("outline_width", 0.015)
		_shared_outline_mat.set_shader_parameter("distance_scale_strength", 1.0)
	_outline_mat = _shared_outline_mat

	_primary_outline_mat = ShaderMaterial.new()
	_primary_outline_mat.shader = OUTLINE_SHADER
	_primary_outline_mat.set_shader_parameter("outline_color", Color(0.05, 0.04, 0.09, 1.0))
	_primary_outline_mat.set_shader_parameter("skin_outline_color", Color(0.14, 0.07, 0.08, 1.0))
	_primary_outline_mat.set_shader_parameter("outline_width", 0.015)
	_primary_outline_mat.set_shader_parameter("distance_scale_strength", 1.0)
	_primary_outline_mat.set_shader_parameter("albedo_blend", 0.14)

	_primary_mat = _make_toon_mat(Color(0.22, 0.44, 0.82), Color(0.62, 0.84, 0.96))
	_primary_mat.next_pass = _primary_outline_mat
	_secondary_mat = _make_toon_mat(Color(0.16, 0.18, 0.27), Color(0.50, 0.60, 0.78))
	_skin_mat = _make_toon_mat(Color(0.93, 0.74, 0.60), Color(0.94, 0.72, 0.58))
	_skin_mat.set_shader_parameter("material_surface_type", HERO_COLOR_SCRIPT.SURFACE_SKIN)
	_skin_mat.set_shader_parameter("specular_strength", 0.0)
	_skin_mat.set_shader_parameter("rim_strength", 0.07)
	_skin_mat.set_shader_parameter("sss_strength", 0.22)
	_skin_mat.next_pass = _get_cached_outline_mat(Color(0.14, 0.07, 0.08, 1.0), 0.0115)
	_hair_mat = _make_toon_mat(Color(0.12, 0.13, 0.20), Color(0.48, 0.60, 0.84))
	_hair_mat.set_shader_parameter("material_surface_type", HERO_COLOR_SCRIPT.SURFACE_HAIR)
	_hair_mat.set_shader_parameter("specular_strength", 0.0)
	_hair_mat.set_shader_parameter("hair_angel_ring_strength", 1.15)
	_hair_mat.set_shader_parameter("rim_strength", 0.14)
	_hair_mat.next_pass = _get_cached_outline_mat(Color(0.05, 0.04, 0.09, 1.0), 0.013)
	_inner_mat = _make_toon_mat(Color(0.90, 0.89, 0.85), Color(0.84, 0.88, 0.94))
	_inner_mat.set_shader_parameter("rim_strength", 0.12)
	_pants_mat = _make_toon_mat(Color(0.16, 0.19, 0.28), Color(0.46, 0.54, 0.72))
	_glove_mat = _make_toon_mat(Color(0.20, 0.22, 0.30), Color(0.54, 0.64, 0.82))
	_shoe_mat = _make_toon_mat(Color(0.16, 0.16, 0.22), Color(0.46, 0.52, 0.68))
	for cm: ShaderMaterial in [_primary_mat, _secondary_mat, _inner_mat, _pants_mat, _glove_mat, _shoe_mat]:
		cm.set_shader_parameter("material_surface_type", HERO_COLOR_SCRIPT.SURFACE_CLOTH)
		cm.set_shader_parameter("specular_strength", 0.05)
		cm.set_shader_parameter("rim_strength", 0.14)
		_apply_cloth_ao_to_mat(cm)
		_apply_fabric_normal_to_mat(cm)

	_visor_mat = StandardMaterial3D.new()
	_visor_mat.albedo_color = Color(0.85, 0.96, 1.0)
	_visor_mat.emission_enabled = true
	_visor_mat.emission = Color(0.45, 0.88, 1.0)
	_visor_mat.emission_energy_multiplier = 1.65

	_iris_mat = StandardMaterial3D.new()
	_iris_mat.albedo_color = Color(0.16, 0.58, 0.98)
	_iris_mat.emission_enabled = true
	_iris_mat.emission = Color(0.12, 0.45, 0.88)
	_iris_mat.emission_energy_multiplier = 0.65

	body_pivot = Node3D.new()
	body_pivot.name = "BodyPivot"
	add_child(body_pivot)
	_ensure_gimmick_rig()

	var glb_instance: Node3D = _load_base_model()
	if glb_instance != null:
		var found_skel: Skeleton3D = _find_skeleton(glb_instance)
		if found_skel != null:
			_build_glb_rig(glb_instance, found_skel)
			return
		glb_instance.queue_free()

	_build_primitive_fallback()

func _load_base_model() -> Node3D:
	if _external_model_path != "":
		var ext_inst: Node3D = _load_cached_external_model(_external_model_path)
		if ext_inst != null:
			return ext_inst

	if _base_glb_checked:
		if _base_glb_scene != null:
			var c_inst: Node = _base_glb_scene.instantiate()
			if c_inst is Node3D:
				return c_inst as Node3D
			if c_inst != null:
				c_inst.queue_free()
		return null

	_base_glb_checked = true
	if ResourceLoader.exists(BASE_MODEL_PATH):
		var loaded_res: Resource = load(BASE_MODEL_PATH)
		if loaded_res is PackedScene:
			_base_glb_scene = loaded_res as PackedScene
			var inst: Node = _base_glb_scene.instantiate()
			if inst is Node3D:
				return inst as Node3D
			if inst != null:
				inst.queue_free()

	if FileAccess.file_exists(BASE_MODEL_PATH):
		var gltf_doc := GLTFDocument.new()
		var gltf_state := GLTFState.new()
		var abs_path: String = ProjectSettings.globalize_path(BASE_MODEL_PATH)
		var err: Error = gltf_doc.append_from_file(abs_path, gltf_state)
		if err == OK:
			var gen_node: Node = gltf_doc.generate_scene(gltf_state)
			if gen_node is Node3D:
				var ps := PackedScene.new()
				if ps.pack(gen_node) == OK:
					_base_glb_scene = ps
				return gen_node as Node3D
			if gen_node != null:
				gen_node.queue_free()

	return null

func _load_cached_external_model(path: String) -> Node3D:
	if path == "":
		return null
	if _external_glb_scene_cache.has(path):
		var cached_ps: PackedScene = _external_glb_scene_cache[path] as PackedScene
		if cached_ps != null:
			var c_inst: Node = cached_ps.instantiate()
			if c_inst is Node3D:
				return c_inst as Node3D
			if c_inst != null:
				c_inst.queue_free()
		return null
	if ResourceLoader.exists(path):
		var res: Resource = load(path)
		if res is PackedScene:
			_external_glb_scene_cache[path] = res
			var r_inst: Node = (res as PackedScene).instantiate()
			if r_inst is Node3D:
				return r_inst as Node3D
			if r_inst != null:
				r_inst.queue_free()
	if FileAccess.file_exists(path):
		var gltf_doc := GLTFDocument.new()
		var gltf_state := GLTFState.new()
		var abs_path: String = ProjectSettings.globalize_path(path)
		if gltf_doc.append_from_file(abs_path, gltf_state) == OK:
			var gen_node: Node = gltf_doc.generate_scene(gltf_state)
			if gen_node is Node3D:
				var ps := PackedScene.new()
				if ps.pack(gen_node) == OK:
					_external_glb_scene_cache[path] = ps
				return gen_node as Node3D
			if gen_node != null:
				gen_node.queue_free()
	return null

static func _detect_vroid_or_external_skeleton(skel: Skeleton3D) -> bool:
	if skel == null:
		return false
	if skel.find_bone("J_Bip_C_Hips") >= 0 or skel.find_bone("J_Bip_C_Head") >= 0:
		return true
	if skel.find_bone("DEF-hips") < 0 and skel.find_bone("Hips") >= 0:
		return true
	return false

func _find_skeleton(node: Node) -> Skeleton3D:
	if node is Skeleton3D:
		return node as Skeleton3D
	for ch in node.get_children():
		var found: Skeleton3D = _find_skeleton(ch)
		if found != null:
			return found
	return null

func _find_animation_player(node: Node) -> AnimationPlayer:
	if node is AnimationPlayer:
		return node as AnimationPlayer
	for ch in node.get_children():
		var found: AnimationPlayer = _find_animation_player(ch)
		if found != null:
			return found
	return null

func _find_bone_name(skel: Skeleton3D, candidates: PackedStringArray) -> String:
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

func _create_bone_attachment(skel: Skeleton3D, attach_name: String, candidates: PackedStringArray) -> BoneAttachment3D:
	var bone_name: String = _find_bone_name(skel, candidates)
	if bone_name == "":
		return null
	var ba := BoneAttachment3D.new()
	ba.name = attach_name
	ba.bone_name = bone_name
	skel.add_child(ba)
	return ba

func _build_glb_rig(glb_instance: Node3D, skel: Skeleton3D) -> void:
	_use_glb_model = true
	_glb_root = glb_instance
	_glb_root.name = "ExternalCharacterGLB" if _external_model_path != "" else "BaseFighterGLB"
	_glb_root.position = Vector3.ZERO
	_glb_root.rotation = Vector3.ZERO
	_glb_root.scale = Vector3.ONE
	body_pivot.add_child(_glb_root)

	_skeleton = skel
	_base_skeleton = skel
	_floor_foot_bone_ids = PackedInt32Array()
	for fb_name in ["DEF-foot.L", "DEF-foot.R", "DEF-toe.L", "DEF-toe.R", "foot.L", "foot.R", "LeftFoot", "RightFoot"]:
		var fbi := skel.find_bone(fb_name)
		if fbi >= 0 and not _floor_foot_bone_ids.has(fbi):
			_floor_foot_bone_ids.append(fbi)
	_is_vroid_or_external_mesh = _detect_vroid_or_external_skeleton(skel) or (_external_model_path != "")
	_anim_player = _find_animation_player(_glb_root)
	_base_anim_player = _anim_player
	_apply_glb_toon_materials(_glb_root)
	_configure_animation_player()

	# Compatibility dummy pivots (guaranteed non-null for tests/callers; head_pivot.visible synced in _set_human_body_visible)
	torso_pivot = Node3D.new()
	torso_pivot.name = "TorsoPivot"
	torso_pivot.position = Vector3(0.0, 0.78, 0.0)
	body_pivot.add_child(torso_pivot)

	head_pivot = Node3D.new()
	head_pivot.name = "HeadPivot"
	head_pivot.position = Vector3(0.0, 0.51, 0.0)
	torso_pivot.add_child(head_pivot)

	left_arm_pivot = Node3D.new()
	left_arm_pivot.name = "LeftArmPivot"
	left_arm_pivot.position = Vector3(0.19, 0.66, -0.06)
	torso_pivot.add_child(left_arm_pivot)

	left_elbow_pivot = Node3D.new()
	left_elbow_pivot.name = "LeftElbowPivot"
	left_elbow_pivot.position = Vector3(0.0, -0.27, 0.0)
	left_arm_pivot.add_child(left_elbow_pivot)

	right_arm_pivot = Node3D.new()
	right_arm_pivot.name = "RightArmPivot"
	right_arm_pivot.position = Vector3(-0.19, 0.66, -0.06)
	torso_pivot.add_child(right_arm_pivot)

	right_elbow_pivot = Node3D.new()
	right_elbow_pivot.name = "RightElbowPivot"
	right_elbow_pivot.position = Vector3(0.0, -0.27, 0.0)
	right_arm_pivot.add_child(right_elbow_pivot)

	left_leg_pivot = Node3D.new()
	left_leg_pivot.name = "LeftLegPivot"
	left_leg_pivot.position = Vector3(0.11, 0.88, 0.0)
	body_pivot.add_child(left_leg_pivot)

	left_knee_pivot = Node3D.new()
	left_knee_pivot.name = "LeftKneePivot"
	left_knee_pivot.position = Vector3(0.0, -0.40, 0.0)
	left_leg_pivot.add_child(left_knee_pivot)

	right_leg_pivot = Node3D.new()
	right_leg_pivot.name = "RightLegPivot"
	right_leg_pivot.position = Vector3(-0.11, 0.88, 0.0)
	body_pivot.add_child(right_leg_pivot)

	right_knee_pivot = Node3D.new()
	right_knee_pivot.name = "RightKneePivot"
	right_knee_pivot.position = Vector3(0.0, -0.40, 0.0)
	right_leg_pivot.add_child(right_knee_pivot)

	# Awakening rig root mounted directly under body_pivot at y=0.90 (exact match to old 0.78+0.12)
	# so Susanoo (feet at y_local=-0.90 -> y=0.0), Kaido Dragon/Hybrid, Kurama, LoL & One Piece awakenings
	# stay visible and grounded even when _glb_root is hidden!
	awakening_rig_root = Node3D.new()
	awakening_rig_root.name = "AwakeningRigRoot"
	awakening_rig_root.position = Vector3(0.0, 0.90, 0.0)
	body_pivot.add_child(awakening_rig_root)

	# Universal BoneAttachment3D sockets
	_head_bone_attach = _create_bone_attachment(_skeleton, "HeadBoneAttach", HEAD_BONE_CANDIDATES)
	_chest_bone_attach = _create_bone_attachment(_skeleton, "ChestBoneAttach", CHEST_BONE_CANDIDATES)
	_hips_bone_attach = _create_bone_attachment(_skeleton, "HipsBoneAttach", HIPS_BONE_CANDIDATES)
	_right_hand_bone_attach = _create_bone_attachment(_skeleton, "RightHandBoneAttach", RIGHT_HAND_BONE_CANDIDATES)
	_left_hand_bone_attach = _create_bone_attachment(_skeleton, "LeftHandBoneAttach", LEFT_HAND_BONE_CANDIDATES)
	_right_foot_bone_attach = _create_bone_attachment(_skeleton, "RightFootBoneAttach", RIGHT_FOOT_BONE_CANDIDATES)
	_left_foot_bone_attach = _create_bone_attachment(_skeleton, "LeftFootBoneAttach", LEFT_FOOT_BONE_CANDIDATES)

	# Calibrated Head Sockets (DEF-head rest y=1.569, crown y=1.829, center +0.128, forehead +0.195)
	var head_socket_parent: Node3D = _head_bone_attach if _head_bone_attach != null else head_pivot
	_face_patch_mesh_inst = MeshInstance3D.new()
	_face_patch_mesh_inst.name = "FaceOverlayPatch"
	_face_patch_mesh_inst.mesh = RIG_BUILDER.build_curved_face_patch_mesh()
	_face_patch_mesh_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_face_patch_mesh_inst.material_override = RIG_BUILDER.get_cached_face_mat(_get_face_tex_path_for_accessory(_active_acc_id))
	_face_patch_mesh_inst.visible = not _is_vroid_or_external_mesh
	head_socket_parent.add_child(_face_patch_mesh_inst)

	style_ornament_root = Node3D.new()
	style_ornament_root.name = "StyleOrnaments"
	style_ornament_root.position = Vector3(0.0, 0.015, 0.0)
	style_ornament_root.scale = Vector3.ONE * 0.48
	style_ornament_root.visible = not _is_vroid_or_external_mesh
	head_socket_parent.add_child(style_ornament_root)

	accessory_head_attach = Node3D.new()
	accessory_head_attach.name = "AccessoryHeadAttach"
	accessory_head_attach.position = Vector3(0.0, -0.035, 0.0)
	accessory_head_attach.scale = Vector3.ONE * 0.52
	head_socket_parent.add_child(accessory_head_attach)

	# Calibrated Back & Torso Sockets (DEF-spine.003 rest y=1.315, shoulders +0.145, back z=-0.164, waist -0.265)
	var chest_socket_parent: Node3D = _chest_bone_attach if _chest_bone_attach != null else torso_pivot
	accessory_back_attach = Node3D.new()
	accessory_back_attach.name = "AccessoryBackAttach"
	accessory_back_attach.position = Vector3(0.0, 0.04, -0.17)
	accessory_back_attach.scale = Vector3(0.92, 0.94, 0.92)
	chest_socket_parent.add_child(accessory_back_attach)

	accessory_torso_attach = Node3D.new()
	accessory_torso_attach.name = "AccessoryTorsoAttach"
	accessory_torso_attach.position = Vector3(0.0, -0.27, 0.0)
	accessory_torso_attach.scale = Vector3(0.90, 0.92, 0.88)
	chest_socket_parent.add_child(accessory_torso_attach)

	# Calibrated Hand Sockets (DEF-hand.R / DEF-hand.L: +Y points wrist->knuckles, +Z points out thumb/weapon axis!)
	var r_hand_parent: Node3D = _right_hand_bone_attach if _right_hand_bone_attach != null else right_elbow_pivot
	right_hand_attach = Node3D.new()
	right_hand_attach.name = "RightHandAttach"
	right_hand_attach.position = Vector3(0.0, 0.075, 0.015)
	right_hand_attach.rotation = Vector3.ZERO
	r_hand_parent.add_child(right_hand_attach)

	var l_hand_parent: Node3D = _left_hand_bone_attach if _left_hand_bone_attach != null else left_elbow_pivot
	left_hand_attach = Node3D.new()
	left_hand_attach.name = "LeftHandAttach"
	left_hand_attach.position = Vector3(0.0, 0.075, 0.015)
	left_hand_attach.rotation = Vector3.ZERO
	l_hand_parent.add_child(left_hand_attach)

	# Calibrated Foot Sockets (DEF-foot.R / DEF-foot.L: +Y ankle->toe, -Z up off sole)
	var r_foot_parent: Node3D = _right_foot_bone_attach if _right_foot_bone_attach != null else right_knee_pivot
	right_foot_attach = Node3D.new()
	right_foot_attach.name = "RightFootAttach"
	right_foot_attach.position = Vector3(0.0, 0.12, -0.06) if _right_foot_bone_attach != null else Vector3(0.0, -0.35, 0.14)
	right_foot_attach.rotation = Vector3.ZERO
	r_foot_parent.add_child(right_foot_attach)

	var l_foot_parent: Node3D = _left_foot_bone_attach if _left_foot_bone_attach != null else left_knee_pivot
	left_foot_attach = Node3D.new()
	left_foot_attach.name = "LeftFootAttach"
	left_foot_attach.position = Vector3(0.0, 0.12, -0.06) if _left_foot_bone_attach != null else Vector3(0.0, -0.35, 0.14)
	left_foot_attach.rotation = Vector3.ZERO
	l_foot_parent.add_child(left_foot_attach)

	_base_socket_xforms = {
		"head": accessory_head_attach.transform,
		"back": accessory_back_attach.transform,
		"torso": accessory_torso_attach.transform,
		"right_hand": right_hand_attach.transform,
		"left_hand": left_hand_attach.transform,
		"right_foot": right_foot_attach.transform,
		"left_foot": left_foot_attach.transform,
	}

	_choreographer = MOTION_CHOREOGRAPHER.new()
	_choreographer.bind_skeleton(_skeleton)
	_cache_gimmick_bones()
	if _is_vroid_or_external_mesh:
		_calibrate_vroid_socket_offsets()

	# Start in Idle immediately so frame 0 is never a T-pose
	var idle_clip: String = _pick_anim(PackedStringArray(["Idle", "Sword_Idle"]))
	if idle_clip != "" and _anim_player != null:
		_anim_player.play(idle_clip)
		_anim_player.advance(0.0)
		_current_anim = idle_clip
		_sync_bone_attachments()

func _compute_rest_basis_conversion(target_skel: Skeleton3D, cands: PackedStringArray) -> Basis:
	if target_skel == null or _base_skeleton == null or target_skel == _base_skeleton:
		return Basis.IDENTITY
	var t_bn := _find_bone_name(target_skel, cands)
	var b_bn := _find_bone_name(_base_skeleton, cands)
	if t_bn == "" or b_bn == "":
		return Basis.IDENTITY
	var t_idx := target_skel.find_bone(t_bn)
	var b_idx := _base_skeleton.find_bone(b_bn)
	if t_idx < 0 or b_idx < 0:
		return Basis.IDENTITY
	var v_basis := target_skel.get_bone_global_rest(t_idx).basis.orthonormalized()
	var b_basis := _base_skeleton.get_bone_global_rest(b_idx).basis.orthonormalized()
	return v_basis.inverse() * b_basis

func _reparent_single_bone_attach(ba: BoneAttachment3D, target_skel: Skeleton3D, cands: PackedStringArray) -> void:
	if not is_instance_valid(ba) or not is_instance_valid(target_skel):
		return
	var bn := _find_bone_name(target_skel, cands)
	if ba.get_parent() != target_skel:
		if ba.get_parent() != null:
			ba.get_parent().remove_child(ba)
		ba.bone_idx = mini(ba.bone_idx, target_skel.get_bone_count() - 1)
		target_skel.add_child(ba)
	if bn != "":
		ba.bone_name = bn
		ba.bone_idx = target_skel.find_bone(bn)

func _rebind_bone_attachments_to_skeleton(target_skel: Skeleton3D, use_modular_v3_basis: bool) -> void:
	if target_skel == null:
		return
	_reparent_single_bone_attach(_head_bone_attach, target_skel, HEAD_BONE_CANDIDATES)
	_reparent_single_bone_attach(_chest_bone_attach, target_skel, CHEST_BONE_CANDIDATES)
	_reparent_single_bone_attach(_hips_bone_attach, target_skel, HIPS_BONE_CANDIDATES)
	_reparent_single_bone_attach(_right_hand_bone_attach, target_skel, RIGHT_HAND_BONE_CANDIDATES)
	_reparent_single_bone_attach(_left_hand_bone_attach, target_skel, LEFT_HAND_BONE_CANDIDATES)
	_reparent_single_bone_attach(_right_foot_bone_attach, target_skel, RIGHT_FOOT_BONE_CANDIDATES)
	_reparent_single_bone_attach(_left_foot_bone_attach, target_skel, LEFT_FOOT_BONE_CANDIDATES)

	if not use_modular_v3_basis:
		if accessory_head_attach != null and _base_socket_xforms.has("head"):
			accessory_head_attach.transform = _base_socket_xforms["head"] as Transform3D
		if accessory_back_attach != null and _base_socket_xforms.has("back"):
			accessory_back_attach.transform = _base_socket_xforms["back"] as Transform3D
		if accessory_torso_attach != null and _base_socket_xforms.has("torso"):
			accessory_torso_attach.transform = _base_socket_xforms["torso"] as Transform3D
		if right_hand_attach != null and _base_socket_xforms.has("right_hand"):
			right_hand_attach.transform = _base_socket_xforms["right_hand"] as Transform3D
		if left_hand_attach != null and _base_socket_xforms.has("left_hand"):
			left_hand_attach.transform = _base_socket_xforms["left_hand"] as Transform3D
		if right_foot_attach != null and _base_socket_xforms.has("right_foot"):
			right_foot_attach.transform = _base_socket_xforms["right_foot"] as Transform3D
		if left_foot_attach != null and _base_socket_xforms.has("left_foot"):
			left_foot_attach.transform = _base_socket_xforms["left_foot"] as Transform3D
		return

	var rel_hd := _compute_rest_basis_conversion(target_skel, HEAD_BONE_CANDIDATES)
	var rel_ch := _compute_rest_basis_conversion(target_skel, CHEST_BONE_CANDIDATES)
	var rel_rh := _compute_rest_basis_conversion(target_skel, RIGHT_HAND_BONE_CANDIDATES)
	var rel_lh := _compute_rest_basis_conversion(target_skel, LEFT_HAND_BONE_CANDIDATES)
	var rel_rf := _compute_rest_basis_conversion(target_skel, RIGHT_FOOT_BONE_CANDIDATES)
	var rel_lf := _compute_rest_basis_conversion(target_skel, LEFT_FOOT_BONE_CANDIDATES)

	if accessory_head_attach != null and _base_socket_xforms.has("head"):
		var b_hd := _base_socket_xforms["head"] as Transform3D
		accessory_head_attach.transform = Transform3D(rel_hd * b_hd.basis, rel_hd * b_hd.origin)
	if accessory_back_attach != null and _base_socket_xforms.has("back"):
		var b_bk := _base_socket_xforms["back"] as Transform3D
		accessory_back_attach.transform = Transform3D(rel_ch * b_bk.basis, rel_ch * b_bk.origin)
	if accessory_torso_attach != null and _base_socket_xforms.has("torso"):
		var b_tr := _base_socket_xforms["torso"] as Transform3D
		accessory_torso_attach.transform = Transform3D(rel_ch * b_tr.basis, rel_ch * b_tr.origin)
	if right_hand_attach != null:
		right_hand_attach.transform = Transform3D(rel_rh, rel_rh * Vector3(0.0, 0.068, 0.014))
	if left_hand_attach != null:
		left_hand_attach.transform = Transform3D(rel_lh, rel_lh * Vector3(0.0, 0.068, 0.014))
	if right_foot_attach != null and _base_socket_xforms.has("right_foot"):
		var b_rf := _base_socket_xforms["right_foot"] as Transform3D
		right_foot_attach.transform = Transform3D(rel_rf * b_rf.basis, rel_rf * b_rf.origin)
	if left_foot_attach != null and _base_socket_xforms.has("left_foot"):
		var b_lf := _base_socket_xforms["left_foot"] as Transform3D
		left_foot_attach.transform = Transform3D(rel_lf * b_lf.basis, rel_lf * b_lf.origin)

func _refresh_bound_skeleton_caches() -> void:
	_floor_foot_bone_ids = PackedInt32Array()
	if _skeleton != null:
		for fb_name in ["DEF-foot.L", "DEF-foot.R", "DEF-toe.L", "DEF-toe.R", "mixamorig_LeftFoot", "mixamorig_RightFoot", "mixamorig_LeftToeBase", "mixamorig_RightToeBase", "foot.L", "foot.R", "LeftFoot", "RightFoot"]:
			var fbi := _skeleton.find_bone(fb_name)
			if fbi >= 0 and not _floor_foot_bone_ids.has(fbi):
				_floor_foot_bone_ids.append(fbi)
	_leg_ik_bound_skel = null
	_anim_clip_cache.clear()
	_current_anim = ""
	_was_mixamo_clip_active = false
	if _choreographer != null:
		_choreographer.reset_pose()
		_choreographer.bind_skeleton(_skeleton)
	_cache_gimmick_bones()
	var idle_clip: String = _pick_anim(PackedStringArray(["Idle", "Sword_Idle"]))
	if idle_clip != "" and _anim_player != null:
		_anim_player.play(idle_clip)
		_anim_player.advance(0.0)
		if _modular_v3_active and _modular_assembler != null and not _anim_player.is_inside_tree():
			_modular_assembler.apply_animation_tracks_direct(_anim_player.get_animation(idle_clip), 0.0)
		_current_anim = idle_clip
	_sync_bone_attachments()

func _restore_base_glb_rig_from_modular_v3() -> void:
	if not _modular_v3_active:
		return
	_modular_v3_active = false
	_modular_toon_mats.clear()
	if _modular_assembler != null:
		_modular_assembler.visible = false
	if _glb_root != null:
		_glb_root.visible = true
		_glb_root.scale = Vector3.ONE
	if _base_skeleton != null:
		_skeleton = _base_skeleton
	if _base_anim_player != null:
		_anim_player = _base_anim_player
	_rebind_bone_attachments_to_skeleton(_skeleton, false)
	_refresh_bound_skeleton_caches()
	if _face_patch_mesh_inst != null:
		_face_patch_mesh_inst.visible = not _is_vroid_or_external_mesh

func _calibrate_vroid_socket_offsets() -> void:
	# VRoid J_Bip_* skeletons use Y-up head origin at neck base and X-aligned hand palms;
	# adjust attachment offsets so EMPED accessories & weapons seat cleanly without touching base_fighter.glb.
	if _skeleton == null:
		return
	var has_jbip: bool = (_skeleton.find_bone("J_Bip_C_Head") >= 0 or _skeleton.find_bone("J_Bip_R_Hand") >= 0)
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

func _apply_glb_toon_materials(node: Node) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.mesh != null:
			if _is_vroid_or_external_mesh:
				var ext_surfs: int = mi.mesh.get_surface_count()
				for s in ext_surfs:
					var sname: String = mi.mesh.surface_get_name(s)
					var bmat: Material = mi.mesh.surface_get_material(s)
					mi.set_surface_override_material(s, _apply_external_vroid_toon_material(sname, bmat))
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
				for ch_ext in node.get_children():
					_apply_glb_toon_materials(ch_ext)
				return
			if _skeleton != null:
				var seg_mesh := _get_segmented_glb_mesh(mi.mesh, _skeleton)
				if seg_mesh != null:
					mi.mesh = seg_mesh
					for pm: ShaderMaterial in [_primary_mat, _secondary_mat]:
						pm.set_shader_parameter("use_region_palette", 1.0)
					if _primary_outline_mat != null:
						_primary_outline_mat.set_shader_parameter("use_region_palette", 1.0)
					_secondary_mat.set_shader_parameter("shade_mult", 0.84)
			var surf_count: int = mi.mesh.get_surface_count()
			for s in surf_count:
				var surf_name: String = mi.mesh.surface_get_name(s)
				var base_mat: Material = mi.mesh.surface_get_material(s)
				var mat_name: String = base_mat.resource_name if base_mat != null else ""
				var key: String = (surf_name + " " + mat_name).to_lower()
				var chosen: Material = _resolve_glb_surface_material(s, key, base_mat)
				mi.set_surface_override_material(s, chosen)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	for ch in node.get_children():
		_apply_glb_toon_materials(ch)

func _apply_external_vroid_toon_material(surf_name: String, base_mat: Material) -> Material:
	var key_l: String = (surf_name + " " + (base_mat.resource_name if base_mat != null else "")).to_lower()
	# Preserve alpha-cutout eyelash/eyebrow/linework surfaces cleanly without bloated inverted-hull outlines
	var is_cutout: bool = key_l.contains("eyelash") or key_l.contains("eyebrow") or key_l.contains("eyeline") or key_l.contains("eyeextra")
	if base_mat is BaseMaterial3D:
		var bm := base_mat as BaseMaterial3D
		if bm.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR or is_cutout:
			return base_mat
		var toon_mat := ShaderMaterial.new()
		toon_mat.shader = TOON_SHADER
		toon_mat.set_shader_parameter("use_region_palette", 0.0)
		var clean_col := HERO_COLOR_SCRIPT.sanitize_painterly_color(bm.albedo_color)
		toon_mat.set_shader_parameter("albedo_color", clean_col)
		toon_mat.set_shader_parameter("rim_color", clean_col.lightened(0.32))
		var is_skin_ext := key_l.contains("face") or key_l.contains("skin")
		var is_hair_ext := key_l.contains("hair")
		if is_skin_ext:
			toon_mat.set_shader_parameter("material_surface_type", HERO_COLOR_SCRIPT.SURFACE_SKIN)
			toon_mat.set_shader_parameter("specular_strength", 0.0)
			toon_mat.set_shader_parameter("rim_strength", 0.08)
			toon_mat.set_shader_parameter("sss_strength", 0.22)
		elif is_hair_ext:
			toon_mat.set_shader_parameter("material_surface_type", HERO_COLOR_SCRIPT.SURFACE_HAIR)
			toon_mat.set_shader_parameter("specular_strength", 0.0)
			toon_mat.set_shader_parameter("hair_angel_ring_strength", 0.54)
			toon_mat.set_shader_parameter("rim_strength", 0.14)
		else:
			toon_mat.set_shader_parameter("material_surface_type", HERO_COLOR_SCRIPT.SURFACE_CLOTH)
			toon_mat.set_shader_parameter("specular_strength", 0.05)
			toon_mat.set_shader_parameter("rim_strength", 0.14)
			_apply_cloth_ao_to_mat(toon_mat)
		if bm.albedo_texture != null:
			toon_mat.set_shader_parameter("albedo_tex", bm.albedo_texture)
			toon_mat.set_shader_parameter("use_albedo_tex", 1.0)
		if not key_l.contains("face") and not key_l.contains("iris") and not key_l.contains("highlight"):
			var stype := HERO_COLOR_SCRIPT.SURFACE_HAIR if is_hair_ext else HERO_COLOR_SCRIPT.SURFACE_CLOTH
			var ink := HERO_COLOR_SCRIPT.pick_outline_ink_for_color(clean_col, stype)
			toon_mat.next_pass = _get_cached_outline_mat(ink, 0.015)
		_toon_mats.append(toon_mat)
		return toon_mat
	return _make_toon_mat(Color(0.85, 0.87, 0.90), Color(0.92, 0.91, 0.88))

static func _get_segmented_glb_mesh(orig_mesh: Mesh, skel: Skeleton3D) -> ArrayMesh:
	var cache_key := orig_mesh.get_rid()
	if _segmented_mesh_cache.has(cache_key):
		return _segmented_mesh_cache[cache_key] as ArrayMesh
	var surf_count := orig_mesh.get_surface_count()
	if surf_count == 0:
		return null

	var remapped := ArrayMesh.new()
	var any_remap := false
	for s in surf_count:
		var arrays := orig_mesh.surface_get_arrays(s)
		if arrays.is_empty():
			continue
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var bones_var: Variant = arrays[Mesh.ARRAY_BONES]
		var weights_var: Variant = arrays[Mesh.ARRAY_WEIGHTS]
		if verts.is_empty() or not (bones_var is PackedInt32Array) or not (weights_var is PackedFloat32Array):
			remapped.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
			var bm := orig_mesh.surface_get_material(s)
			if bm:
				remapped.surface_set_material(s, bm)
			remapped.surface_set_name(s, orig_mesh.surface_get_name(s))
			continue

		var bones: PackedInt32Array = bones_var
		var weights: PackedFloat32Array = weights_var
		var colors := PackedColorArray()
		var uv2s := PackedVector2Array()
		colors.resize(verts.size())
		uv2s.resize(verts.size())

		for i in verts.size():
			var v := verts[i]
			var best_b := -1
			var best_w := -1.0
			for k in 4:
				var idx := i * 4 + k
				if idx < weights.size() and weights[idx] > best_w:
					best_w = weights[idx]
					best_b = bones[idx]
			var bn := skel.get_bone_name(best_b).to_lower() if best_b >= 0 else ""

			# Encode exact clothing region weight vector summing cleanly to 1.0:
			# COLOR = (jacket, skin, pants, glove), UV2 = (forearm, trim), implicit remainder = boots!
			var c := Color(1.0, 0.0, 0.0, 0.0)
			var u2 := Vector2.ZERO
			if bn.contains("head"):
				c = Color(0.0, 1.0, 0.0, 0.0)
			elif bn.contains("neck"):
				if v.y <= 1.495:
					c = Color(0.0, 0.0, 0.0, 0.0)
					u2 = Vector2(0.0, 1.0)
				else:
					c = Color(0.0, 1.0, 0.0, 0.0)
			elif bn.contains("spine.003"):
				if v.y >= 1.465 and v.z > 0.045:
					c = Color(0.0, 0.0, 0.0, 0.0)
					u2 = Vector2(0.0, 1.0)
				else:
					c = Color(1.0, 0.0, 0.0, 0.0)
			elif bn.contains("spine.002"):
				c = Color(1.0, 0.0, 0.0, 0.0)
			elif bn.contains("spine.001"):
				if v.y <= 1.045:
					c = Color(0.0, 0.0, 0.0, 0.0)
					u2 = Vector2(0.0, 1.0)
				else:
					c = Color(1.0, 0.0, 0.0, 0.0)
			elif bn.contains("hips"):
				c = Color(0.0, 0.0, 1.0, 0.0)
			elif bn.contains("shoulder") or bn.contains("upper_arm"):
				c = Color(1.0, 0.0, 0.0, 0.0)
			elif bn.contains("forearm"):
				c = Color(0.0, 0.0, 0.0, 0.0)
				u2 = Vector2(1.0, 0.0)
			elif bn.contains("hand") or bn.contains("thumb") or bn.contains("f_"):
				c = Color(0.0, 0.0, 0.0, 1.0)
			elif bn.contains("thigh"):
				c = Color(0.0, 0.0, 1.0, 0.0)
			elif bn.contains("shin"):
				if v.y <= 0.165:
					c = Color(0.0, 0.0, 0.0, 0.0) # boot shaft / ankle
				else:
					c = Color(0.0, 0.0, 1.0, 0.0)
			elif bn.contains("foot") or bn.contains("toe"):
				c = Color(0.0, 0.0, 0.0, 0.0) # boot remainder = 1.0
			colors[i] = c
			uv2s[i] = u2

		arrays[Mesh.ARRAY_COLOR] = colors
		arrays[Mesh.ARRAY_TEX_UV2] = uv2s
		remapped.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		var orig_mat := orig_mesh.surface_get_material(s)
		if orig_mat:
			remapped.surface_set_material(s, orig_mat)
		remapped.surface_set_name(s, orig_mesh.surface_get_name(s))
		any_remap = true

	if any_remap:
		_segmented_mesh_cache[cache_key] = remapped
		return remapped
	return null

func _resolve_glb_surface_material(surf_idx: int, key: String, base_mat: Material) -> Material:
	if key.contains("m_main"):
		return _primary_mat
	if key.contains("m_joints") or key.contains("joint") or key.contains("inner") or key.contains("under"):
		return _secondary_mat
	if key.contains("eye") or key.contains("iris"):
		return _iris_mat
	if key.contains("skin") or key.contains("face"):
		return _skin_mat
	if key.contains("hair"):
		return _hair_mat
	if key.contains("pants") or key.contains("bottom") or key.contains("trouser") or key.contains("shorts"):
		return _pants_mat
	if key.contains("glove") or key.contains("gauntlet"):
		return _glove_mat
	if key.contains("shoe") or key.contains("boot") or key.contains("foot"):
		return _shoe_mat
	if key.contains("main") or key.contains("jacket") or key.contains("shirt") or key.contains("cloth") or key.contains("armor"):
		return _primary_mat
	if surf_idx == 0 and key.strip_edges() == "":
		return _primary_mat
	if surf_idx == 1 and key.strip_edges() == "":
		return _secondary_mat

	# Unknown surface on a future swapped VRoid/Tripo3D .glb: wrap in cel-shaded toon + ink outline
	# and register in _toon_mats so hit-flash / freeze / invincibility alpha work automatically!
	var col := Color(0.74, 0.78, 0.86)
	if base_mat is BaseMaterial3D:
		col = (base_mat as BaseMaterial3D).albedo_color
	return _make_toon_mat(col, col.lightened(0.35))

func _configure_animation_player() -> void:
	if _anim_player == null:
		if _is_vroid_or_external_mesh and _glb_root != null:
			_anim_player = AnimationPlayer.new()
			_anim_player.name = "ExternalAnimPlayer"
			_glb_root.add_child(_anim_player)
		else:
			return
	var is_default_base := (not _is_vroid_or_external_mesh and _external_model_path == "")
	if not is_default_base or not _base_loops_configured:
		if is_default_base:
			_base_loops_configured = true
		for cname in LOOPING_CLIP_NAMES:
			if _anim_player.has_animation(cname):
				var anim: Animation = _anim_player.get_animation(cname)
				if anim != null:
					anim.loop_mode = Animation.LOOP_LINEAR
	# Only mount DEF-bone UAL2 library directly when skeleton has DEF-hips (retargeted VRoid packs use SkeletonProfileHumanoid)
	var has_def_bones: bool = (_skeleton != null and _skeleton.find_bone("DEF-hips") >= 0)
	if has_def_bones or not _is_vroid_or_external_mesh:
		var ual2_lib := _get_or_load_ual2_library()
		if ual2_lib != null and not _anim_player.has_animation_library("ual2"):
			_anim_player.add_animation_library("ual2", ual2_lib)
		var mix_core_lib := _get_or_load_mixamo_core_library()
		if mix_core_lib != null and not _anim_player.has_animation_library("mixamo"):
			_anim_player.add_animation_library("mixamo", mix_core_lib)
		var mix_cap_lib := _get_or_load_mixamo_capoeira_library()
		if mix_cap_lib != null and not _anim_player.has_animation_library("mixamo_capoeira"):
			_anim_player.add_animation_library("mixamo_capoeira", mix_cap_lib)
		MOTION_CHOREOGRAPHER.attach_mixamo_action_adventure(_anim_player)
		MOTION_CHOREOGRAPHER.MOTION_LIBRARY_LOADER.attach_to_player(_anim_player)
		MOTION_CHOREOGRAPHER.attach_external_cc0(_anim_player)
	# Drive skeleton evaluation manually from update_pose() so AnimationPlayer never overwrites procedural bone overlays
	_anim_player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL

static func is_mixamo_clip(clip_name: String) -> bool:
	return MOTION_CHOREOGRAPHER.is_mixamo_clip_name(clip_name)

static func _load_shared_glb_anim_library(glb_path: String, loop_clips: PackedStringArray = PackedStringArray()) -> AnimationLibrary:
	var scene: PackedScene = ResourceLoader.load(glb_path) as PackedScene if ResourceLoader.exists(glb_path) else null
	if scene == null:
		return null
	var inst := scene.instantiate()
	if inst == null:
		return null
	var src_ap: AnimationPlayer = null
	var stack: Array[Node] = [inst]
	while not stack.is_empty():
		var cur := stack.pop_back() as Node
		if cur is AnimationPlayer:
			src_ap = cur as AnimationPlayer
			break
		for ch in cur.get_children():
			stack.append(ch)
	var lib: AnimationLibrary = null
	if src_ap != null:
		lib = AnimationLibrary.new()
		for aname in src_ap.get_animation_list():
			var orig: Animation = src_ap.get_animation(aname)
			if orig != null:
				if loop_clips.has(aname):
					orig.loop_mode = Animation.LOOP_LINEAR
				lib.add_animation(aname, orig)
	inst.free()
	return lib

static func _get_or_load_mixamo_core_library() -> AnimationLibrary:
	if _shared_mixamo_core_checked:
		return _shared_mixamo_core_library
	_shared_mixamo_core_checked = true
	_shared_mixamo_core_library = _load_shared_glb_anim_library(MIXAMO_CORE_GLB_PATH, MIXAMO_CORE_LOOP_CLIPS)
	return _shared_mixamo_core_library

static func _get_or_load_mixamo_capoeira_library() -> AnimationLibrary:
	if _shared_mixamo_capoeira_checked:
		return _shared_mixamo_capoeira_library
	_shared_mixamo_capoeira_checked = true
	_shared_mixamo_capoeira_library = _load_shared_glb_anim_library(MIXAMO_CAPOEIRA_GLB_PATH, MIXAMO_CAPOEIRA_LOOP_CLIPS)
	return _shared_mixamo_capoeira_library

static func _get_or_load_ual2_library() -> AnimationLibrary:
	if _shared_ual2_checked:
		return _shared_ual2_library
	_shared_ual2_checked = true
	var ual_scene: PackedScene = ResourceLoader.load(UAL2_GLB_PATH) as PackedScene if ResourceLoader.exists(UAL2_GLB_PATH) else null
	if ual_scene == null:
		return null
	var ual_inst := ual_scene.instantiate()
	if ual_inst == null:
		return null
	var src_ap: AnimationPlayer = null
	var stack: Array[Node] = [ual_inst]
	while not stack.is_empty():
		var cur := stack.pop_back() as Node
		if cur is AnimationPlayer:
			src_ap = cur as AnimationPlayer
			break
		for ch in cur.get_children():
			stack.append(ch)
	if src_ap != null:
		var lib := AnimationLibrary.new()
		for aname in src_ap.get_animation_list():
			var orig: Animation = src_ap.get_animation(aname)
			if orig == null:
				continue
			if aname in UAL2_LOOP_CLIPS:
				orig.loop_mode = Animation.LOOP_LINEAR
			_sanitize_ual2_clip_root_motion(aname, orig)
			lib.add_animation(aname, orig)
		_shared_ual2_library = lib
	ual_inst.free()
	return _shared_ual2_library

static func _sanitize_ual2_clip_root_motion(clip_name: String, anim: Animation) -> void:
	if anim == null:
		return
	var xz_keep := 0.22
	if clip_name in ["LayToIdle", "Hit_Knockback", "NinjaJump_Land", "Sword_Heavy_Combo"]:
		xz_keep = 0.0
	for t in anim.get_track_count():
		if anim.track_get_type(t) != Animation.TYPE_POSITION_3D:
			continue
		var tp: String = str(anim.track_get_path(t))
		if not tp.ends_with(":DEF-hips"):
			continue
		var kcnt: int = anim.track_get_key_count(t)
		if kcnt <= 1:
			continue
		var p0: Vector3 = anim.track_get_key_value(t, 0) as Vector3
		for k in kcnt:
			var pk: Vector3 = anim.track_get_key_value(t, k) as Vector3
			pk.x = lerpf(p0.x, pk.x, xz_keep)
			pk.z = lerpf(p0.z, pk.z, xz_keep)
			anim.track_set_key_value(t, k, pk)

func _pick_anim(candidates: PackedStringArray, cache_key: String = "") -> String:
	if _anim_player == null:
		return ""
	if cache_key != "" and _anim_clip_cache.has(cache_key):
		return _anim_clip_cache[cache_key]
	var resolved := ""
	for cand in candidates:
		if cand.ends_with("_RM"):
			continue
		if _anim_player.has_animation(cand):
			resolved = cand
			break
	if resolved == "":
		var all_anims: PackedStringArray = _anim_player.get_animation_list()
		for cand in candidates:
			if cand.ends_with("_RM"):
				continue
			var cand_l: String = cand.to_lower()
			for aname in all_anims:
				if aname.ends_with("_RM"):
					continue
				if aname.to_lower() == cand_l:
					resolved = aname
					break
			if resolved != "":
				break
	if cache_key != "":
		_anim_clip_cache[cache_key] = resolved
	return resolved

func _is_looping_clip(clip_name: String) -> bool:
	if _anim_player == null or not _anim_player.has_animation(clip_name):
		return false
	var anim: Animation = _anim_player.get_animation(clip_name)
	return anim != null and anim.loop_mode != Animation.LOOP_NONE

func _play_glb_clip(clip_name: String, blend: float, speed: float, restart: bool = false) -> void:
	if _anim_player == null or clip_name == "":
		return
	var should_start: bool = restart or _current_anim != clip_name
	if not should_start and not _anim_player.is_playing() and _is_looping_clip(clip_name):
		should_start = true
	if should_start:
		_anim_player.speed_scale = speed
		_anim_player.play(clip_name, blend, 1.0)
		if restart:
			_anim_player.seek(0.0, true)
		_current_anim = clip_name
	else:
		_anim_player.speed_scale = speed

func _build_primitive_fallback() -> void:
	_use_glb_model = false

	# Layered Heroic Shonen Torso (3.7-head proportion, athletic V-taper)
	torso_pivot = Node3D.new()
	torso_pivot.name = "TorsoPivot"
	torso_pivot.position = Vector3(0.0, 0.78, 0.0)
	body_pivot.add_child(torso_pivot)

	var jacket_core := _add_taper_cyl(torso_pivot, 0.245, 0.165, 0.48, Vector3(0.0, 0.25, 0.0), _primary_mat)
	jacket_core.scale = Vector3(1.06, 1.0, 0.84)
	var shirt_v := _add_taper_cyl(torso_pivot, 0.095, 0.048, 0.40, Vector3(0.0, 0.26, 0.145), _inner_mat)
	shirt_v.scale = Vector3(1.1, 1.0, 0.45)
	for side: float in [-1.0, 1.0]:
		var lapel := _add_capsule(torso_pivot, 0.032, 0.36, Vector3(side * 0.088, 0.27, 0.175), _secondary_mat)
		lapel.rotation_degrees = Vector3(0.0, 0.0, side * 11.0)
	_add_taper_cyl(torso_pivot, 0.175, 0.205, 0.12, Vector3(0.0, 0.49, -0.015), _secondary_mat)
	_add_taper_cyl(torso_pivot, 0.195, 0.205, 0.10, Vector3(0.0, 0.02, 0.0), _secondary_mat)
	_add_box(torso_pivot, Vector3(0.12, 0.08, 0.05), Vector3(0.0, 0.02, 0.19), _visor_mat)
	_add_taper_cyl(torso_pivot, 0.195, 0.22, 0.13, Vector3(0.0, -0.05, 0.0), _pants_mat)
	for side: float in [-1.0, 1.0]:
		var hem := _add_capsule(torso_pivot, 0.065, 0.16, Vector3(side * 0.185, 0.01, -0.02), _secondary_mat)
		hem.rotation_degrees = Vector3(0.0, 0.0, -side * 16.0)

	# Sleek Heroic Anime Head (3.7-head proportion + scaled head sockets)
	head_pivot = Node3D.new()
	head_pivot.name = "HeadPivot"
	head_pivot.position = Vector3(0.0, 0.51, 0.0)
	torso_pivot.add_child(head_pivot)

	_add_taper_cyl(head_pivot, 0.075, 0.085, 0.11, Vector3(0.0, 0.035, 0.0), _skin_mat)
	var head_sphere := _add_sphere(head_pivot, 0.215, Vector3(0.0, 0.22, 0.0), _skin_mat)
	head_sphere.scale = Vector3(0.94, 1.02, 0.92)
	for side: float in [-1.0, 1.0]:
		var ear := _add_sphere(head_pivot, 0.036, Vector3(side * 0.20, 0.20, -0.015), _skin_mat)
		ear.scale = Vector3(0.65, 1.05, 0.82)

	var hair_cap := _add_sphere(head_pivot, 0.228, Vector3(0.0, 0.275, -0.035), _hair_mat)
	hair_cap.scale = Vector3(1.06, 0.92, 1.08)
	var bang_defs: Array = [
		[Vector3(-0.105, 0.345, 0.165), Vector3(122.0, 0.0, -18.0), 0.056, 0.13],
		[Vector3(-0.038, 0.360, 0.174), Vector3(124.0, 0.0, -6.0), 0.062, 0.14],
		[Vector3(0.045, 0.360, 0.174), Vector3(124.0, 0.0, 8.0), 0.060, 0.135],
		[Vector3(0.112, 0.342, 0.160), Vector3(120.0, 0.0, 20.0), 0.054, 0.125],
		[Vector3(0.0, 0.370, 0.158), Vector3(114.0, 0.0, 0.0), 0.070, 0.135],
	]
	for bang_def: Array in bang_defs:
		var b_pos: Vector3 = bang_def[0]
		var b_rot: Vector3 = bang_def[1]
		var b_rad: float = float(bang_def[2])
		var b_len: float = float(bang_def[3])
		var bang := _add_taper_cyl(head_pivot, 0.006, b_rad, b_len, b_pos, _hair_mat)
		bang.rotation_degrees = b_rot
	for side: float in [-1.0, 1.0]:
		var sb := _add_taper_cyl(head_pivot, 0.042, 0.009, 0.145, Vector3(side * 0.180, 0.175, 0.07), _hair_mat)
		sb.rotation_degrees = Vector3(12.0, 0.0, -side * 10.0)
	var sp_defs: Array = [
		[Vector3(-0.145, 0.40, 0.045), Vector3(18.0, 0.0, 34.0)],
		[Vector3(0.0, 0.435, 0.03), Vector3(24.0, 0.0, 0.0)],
		[Vector3(0.145, 0.40, 0.045), Vector3(18.0, 0.0, -34.0)],
		[Vector3(0.0, 0.355, -0.20), Vector3(-46.0, 0.0, 0.0)],
	]
	for sp_def: Array in sp_defs:
		var s_pos: Vector3 = sp_def[0]
		var s_rot: Vector3 = sp_def[1]
		var tuft := _add_taper_cyl(head_pivot, 0.008, 0.078, 0.185, s_pos, _hair_mat)
		tuft.rotation_degrees = s_rot

	var sclera_mat := StandardMaterial3D.new()
	sclera_mat.albedo_color = Color(0.98, 0.99, 1.0)
	sclera_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var pupil_mat := StandardMaterial3D.new()
	pupil_mat.albedo_color = Color(0.04, 0.05, 0.09)
	pupil_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var catch_mat := StandardMaterial3D.new()
	catch_mat.albedo_color = Color.WHITE
	catch_mat.emission_enabled = true
	catch_mat.emission = Color.WHITE
	catch_mat.emission_energy_multiplier = 1.6
	var brow_mat := StandardMaterial3D.new()
	brow_mat.albedo_color = Color(0.07, 0.08, 0.12)
	brow_mat.roughness = 0.8

	for sx: float in [-0.072, 0.072]:
		var side: float = signf(sx)
		var sclera := _add_sphere(head_pivot, 0.038, Vector3(sx, 0.205, 0.194), sclera_mat)
		sclera.scale = Vector3(1.18, 0.68, 0.28)
		sclera.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var iris := _add_sphere(head_pivot, 0.027, Vector3(sx * 0.96, 0.203, 0.201), _iris_mat)
		iris.scale = Vector3(0.95, 1.00, 0.30)
		iris.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var pupil := _add_sphere(head_pivot, 0.015, Vector3(sx * 0.96, 0.202, 0.206), pupil_mat)
		pupil.scale = Vector3(0.95, 1.00, 0.32)
		pupil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var catch_dot := _add_sphere(head_pivot, 0.008, Vector3(sx + 0.011, 0.214, 0.210), catch_mat)
		catch_dot.scale = Vector3(1.0, 1.0, 0.5)
		catch_dot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var brow := _add_capsule(head_pivot, 0.013, 0.092, Vector3(sx, 0.242, 0.198), brow_mat)
		brow.rotation_degrees = Vector3(0.0, 0.0, 90.0 - side * 14.0)
		brow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var smirk := _add_capsule(head_pivot, 0.006, 0.044, Vector3(0.005, 0.125, 0.198), brow_mat)
	smirk.rotation_degrees = Vector3(0.0, 0.0, 84.0)
	smirk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	style_ornament_root = Node3D.new()
	style_ornament_root.name = "StyleOrnaments"
	style_ornament_root.scale = Vector3.ONE * 0.78
	head_pivot.add_child(style_ornament_root)

	accessory_head_attach = Node3D.new()
	accessory_head_attach.name = "AccessoryHeadAttach"
	accessory_head_attach.position = Vector3(0.0, -0.04, 0.0)
	accessory_head_attach.scale = Vector3.ONE * 0.80
	head_pivot.add_child(accessory_head_attach)

	accessory_back_attach = Node3D.new()
	accessory_back_attach.name = "AccessoryBackAttach"
	accessory_back_attach.position = Vector3(0.0, 0.28, -0.19)
	torso_pivot.add_child(accessory_back_attach)

	accessory_torso_attach = Node3D.new()
	accessory_torso_attach.name = "AccessoryTorsoAttach"
	accessory_torso_attach.position = Vector3.ZERO
	torso_pivot.add_child(accessory_torso_attach)

	awakening_rig_root = Node3D.new()
	awakening_rig_root.name = "AwakeningRigRoot"
	awakening_rig_root.position = Vector3(0.0, 0.90, 0.0)
	body_pivot.add_child(awakening_rig_root)

	left_arm_pivot = Node3D.new()
	left_arm_pivot.name = "LeftArmPivot"
	left_arm_pivot.position = Vector3(-0.31, 0.42, 0.0)
	torso_pivot.add_child(left_arm_pivot)
	_add_sphere(left_arm_pivot, 0.112, Vector3(0.0, 0.02, 0.0), _primary_mat)
	_add_taper_cyl(left_arm_pivot, 0.090, 0.076, 0.20, Vector3(0.0, -0.08, 0.0), _secondary_mat)
	_add_capsule(left_arm_pivot, 0.064, 0.28, Vector3(0.0, -0.14, 0.0), _skin_mat)
	left_elbow_pivot = Node3D.new()
	left_elbow_pivot.name = "LeftElbowPivot"
	left_elbow_pivot.position = Vector3(0.0, -0.27, 0.0)
	left_arm_pivot.add_child(left_elbow_pivot)
	_add_capsule(left_elbow_pivot, 0.056, 0.25, Vector3(0.0, -0.115, 0.0), _skin_mat)
	_add_taper_cyl(left_elbow_pivot, 0.068, 0.062, 0.09, Vector3(0.0, -0.185, 0.0), _secondary_mat)
	_build_sculpted_fist(left_elbow_pivot, false)
	left_hand_attach = Node3D.new()
	left_hand_attach.name = "LeftHandAttach"
	left_hand_attach.position = Vector3(0.0, -0.27, 0.04)
	left_elbow_pivot.add_child(left_hand_attach)

	right_arm_pivot = Node3D.new()
	right_arm_pivot.name = "RightArmPivot"
	right_arm_pivot.position = Vector3(0.31, 0.42, 0.0)
	torso_pivot.add_child(right_arm_pivot)
	_add_sphere(right_arm_pivot, 0.112, Vector3(0.0, 0.02, 0.0), _primary_mat)
	_add_taper_cyl(right_arm_pivot, 0.090, 0.076, 0.20, Vector3(0.0, -0.08, 0.0), _secondary_mat)
	_add_capsule(right_arm_pivot, 0.064, 0.28, Vector3(0.0, -0.14, 0.0), _skin_mat)
	right_elbow_pivot = Node3D.new()
	right_elbow_pivot.name = "RightElbowPivot"
	right_elbow_pivot.position = Vector3(0.0, -0.27, 0.0)
	right_arm_pivot.add_child(right_elbow_pivot)
	_add_capsule(right_elbow_pivot, 0.056, 0.25, Vector3(0.0, -0.115, 0.0), _skin_mat)
	_add_taper_cyl(right_elbow_pivot, 0.068, 0.062, 0.09, Vector3(0.0, -0.185, 0.0), _secondary_mat)
	_build_sculpted_fist(right_elbow_pivot, true)
	right_hand_attach = Node3D.new()
	right_hand_attach.name = "RightHandAttach"
	right_hand_attach.position = Vector3(0.0, -0.27, 0.04)
	right_elbow_pivot.add_child(right_hand_attach)

	left_leg_pivot = Node3D.new()
	left_leg_pivot.name = "LeftLegPivot"
	left_leg_pivot.position = Vector3(-0.13, 0.74, 0.0)
	body_pivot.add_child(left_leg_pivot)
	_add_taper_cyl(left_leg_pivot, 0.115, 0.085, 0.36, Vector3(0.0, -0.17, 0.0), _pants_mat)
	left_knee_pivot = Node3D.new()
	left_knee_pivot.name = "LeftKneePivot"
	left_knee_pivot.position = Vector3(0.0, -0.35, 0.0)
	left_leg_pivot.add_child(left_knee_pivot)
	_add_sphere(left_knee_pivot, 0.056, Vector3(0.0, -0.01, 0.062), _secondary_mat)
	_add_taper_cyl(left_knee_pivot, 0.082, 0.065, 0.33, Vector3(0.0, -0.165, 0.0), _pants_mat)
	_add_taper_cyl(left_knee_pivot, 0.074, 0.074, 0.06, Vector3(0.0, -0.30, 0.0), _inner_mat)
	var lb := _add_capsule(left_knee_pivot, 0.084, 0.25, Vector3(0.0, -0.34, 0.055), _shoe_mat)
	lb.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	_add_box(left_knee_pivot, Vector3(0.165, 0.040, 0.29), Vector3(0.0, -0.382, 0.055), _inner_mat)
	_add_sphere(left_knee_pivot, 0.066, Vector3(0.0, -0.345, 0.15), _inner_mat).scale = Vector3(1.05, 0.78, 0.75)

	right_leg_pivot = Node3D.new()
	right_leg_pivot.name = "RightLegPivot"
	right_leg_pivot.position = Vector3(0.13, 0.74, 0.0)
	body_pivot.add_child(right_leg_pivot)
	_add_taper_cyl(right_leg_pivot, 0.115, 0.085, 0.36, Vector3(0.0, -0.17, 0.0), _pants_mat)
	right_knee_pivot = Node3D.new()
	right_knee_pivot.name = "RightKneePivot"
	right_knee_pivot.position = Vector3(0.0, -0.35, 0.0)
	right_leg_pivot.add_child(right_knee_pivot)
	_add_sphere(right_knee_pivot, 0.056, Vector3(0.0, -0.01, 0.062), _secondary_mat)
	_add_taper_cyl(right_knee_pivot, 0.082, 0.065, 0.33, Vector3(0.0, -0.165, 0.0), _pants_mat)
	_add_taper_cyl(right_knee_pivot, 0.074, 0.074, 0.06, Vector3(0.0, -0.30, 0.0), _inner_mat)
	var rb := _add_capsule(right_knee_pivot, 0.084, 0.25, Vector3(0.0, -0.34, 0.055), _shoe_mat)
	rb.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	_add_box(right_knee_pivot, Vector3(0.165, 0.040, 0.29), Vector3(0.0, -0.382, 0.055), _inner_mat)
	_add_sphere(right_knee_pivot, 0.066, Vector3(0.0, -0.345, 0.15), _inner_mat).scale = Vector3(1.05, 0.78, 0.75)

	left_foot_attach = Node3D.new()
	left_foot_attach.name = "LeftFootAttach"
	left_foot_attach.position = Vector3(0.0, -0.35, 0.14)
	left_knee_pivot.add_child(left_foot_attach)

	right_foot_attach = Node3D.new()
	right_foot_attach.name = "RightFootAttach"
	right_foot_attach.position = Vector3(0.0, -0.35, 0.14)
	right_knee_pivot.add_child(right_foot_attach)

	_choreographer = MOTION_CHOREOGRAPHER.new()

func _sync_glb_region_uniforms(forearm_skin: float = 0.0, trim_col: Color = Color(0.14, 0.14, 0.20), collar_skin: float = 0.0, bare_chest: bool = false) -> void:
	var skin_col := _skin_mat.get_shader_parameter("albedo_color") as Color
	var pants_col := _pants_mat.get_shader_parameter("albedo_color") as Color
	var glove_col := _glove_mat.get_shader_parameter("albedo_color") as Color
	var boot_col := _shoe_mat.get_shader_parameter("albedo_color") as Color
	var bare_f := 1.0 if bare_chest else 0.0
	for pm: ShaderMaterial in [_primary_mat, _secondary_mat]:
		if pm == null:
			continue
		pm.set_shader_parameter("forearm_skin_mix", forearm_skin)
		pm.set_shader_parameter("collar_skin_mix", collar_skin)
		pm.set_shader_parameter("bare_chest_skin", bare_f)
		pm.set_shader_parameter("region_skin_color", skin_col)
		pm.set_shader_parameter("region_pants_color", pants_col)
		pm.set_shader_parameter("region_glove_color", glove_col)
		pm.set_shader_parameter("region_boot_color", boot_col)
		pm.set_shader_parameter("region_trim_color", trim_col)
	if _primary_outline_mat != null:
		_primary_outline_mat.set_shader_parameter("forearm_skin_mix", forearm_skin)
		_primary_outline_mat.set_shader_parameter("collar_skin_mix", collar_skin)
		_primary_outline_mat.set_shader_parameter("bare_chest_skin", bare_f)


func _get_cached_unshaded_mat(key: String, col: Color, emit_col: Color = Color(-1.0, 0.0, 0.0), emit_energy: float = 0.0) -> StandardMaterial3D:
	if _rig_static_mat_cache.has(key):
		return _rig_static_mat_cache[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	if emit_col.r >= 0.0:
		m.emission_enabled = true
		m.emission = emit_col
		m.emission_energy_multiplier = emit_energy
	else:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_rig_static_mat_cache[key] = m
	return m

func _get_cached_torus(inner_r: float, outer_r: float) -> TorusMesh:
	var key := "rt:%.4f:%.4f" % [inner_r, outer_r]
	var tm: TorusMesh = _rig_prim_cache.get(key, null)
	if tm == null:
		tm = TorusMesh.new()
		tm.inner_radius = inner_r
		tm.outer_radius = outer_r
		_rig_prim_cache[key] = tm
	return tm

func _build_glb_anime_face_and_hair(style_id: CharacterStyleData.StyleId) -> void:
	# Multi-layered sculpted anime hair mounted on HeadBoneAttach/StyleOrnaments (14+ parts >= 10 invariant).
	# Facial eyes/brows/scars/mouth are rendered cleanly by the curved FaceOverlayPatch onto DEF-head,
	# so zero primitive dot-eye or smirk geometry is placed here to avoid any overlap.
	var hair_cap := _add_sphere(style_ornament_root, 0.226, Vector3(0.0, 0.324, -0.032), _hair_mat)
	hair_cap.scale = Vector3(0.97, 0.92, 1.07)
	var crown_layer := _add_sphere(style_ornament_root, 0.175, Vector3(0.0, 0.405, -0.055), _hair_mat)
	crown_layer.scale = Vector3(1.02, 0.62, 1.08)
	var back_locks := _add_taper_cyl(style_ornament_root, 0.185, 0.145, 0.24, Vector3(0.0, 0.165, -0.142), _hair_mat)
	back_locks.scale = Vector3(1.08, 1.0, 0.80)

	# Upper sculpted back-crown spikes for silhouette break
	for u_si: float in [-1.0, 1.0]:
		var u_spike := _add_taper_cyl(style_ornament_root, 0.004, 0.044, 0.145, Vector3(u_si * 0.115, 0.395, -0.135), _hair_mat)
		u_spike.rotation_degrees = Vector3(-48.0, u_si * 22.0, -u_si * 24.0)

	# Layered anime forehead hair locks framing the upper hairline without occluding eyes/brows/blindfold
	var bang_defs: Array = [
		[Vector3(-0.125, 0.395, 0.140), Vector3(106.0, -14.0, -32.0), 0.036, 0.082],
		[Vector3(-0.068, 0.412, 0.158), Vector3(104.0, -8.0, -18.0), 0.040, 0.086],
		[Vector3(0.002, 0.418, 0.165), Vector3(102.0, 2.0, 8.0), 0.038, 0.082],
		[Vector3(0.072, 0.412, 0.158), Vector3(104.0, 8.0, 18.0), 0.040, 0.086],
		[Vector3(0.128, 0.394, 0.138), Vector3(106.0, 14.0, 32.0), 0.036, 0.080],
	]
	for bdef: Array in bang_defs:
		var bang := _add_taper_cyl(style_ornament_root, 0.004, float(bdef[2]), float(bdef[3]), bdef[0] as Vector3, _hair_mat)
		bang.rotation_degrees = bdef[1] as Vector3
	for side: float in [-1.0, 1.0]:
		var sideburn := _add_taper_cyl(style_ornament_root, 0.032, 0.007, 0.155, Vector3(side * 0.172, 0.185, 0.088), _hair_mat)
		sideburn.rotation_degrees = Vector3(12.0, 0.0, -side * 10.0)
		var cheek_lock := _add_taper_cyl(style_ornament_root, 0.024, 0.006, 0.130, Vector3(side * 0.186, 0.245, -0.008), _hair_mat)
		cheek_lock.rotation_degrees = Vector3(-16.0, side * 12.0, -side * 16.0)

	# Sharp lower nape locks present on all base heads
	for si: float in [-1.0, 0.0, 1.0]:
		var n_lock := _add_taper_cyl(style_ornament_root, 0.004, 0.038, 0.130, Vector3(si * 0.095, 0.275, -0.210), _hair_mat)
		n_lock.rotation_degrees = Vector3(-60.0, si * 18.0, -si * 16.0)
	# Pure mercenary system: legacy Brawler/Spy/Esper/Samurai style ornaments removed so no halo/goggle/tuft clashes with mercenaries.


func _apply_style_uniforms_only(style_id: CharacterStyleData.StyleId, style_cfg: Dictionary) -> void:
	var visor_col: Color = style_cfg.get("visor_color", Color(0.85, 0.92, 0.96))
	_inner_mat.set_shader_parameter("albedo_color", Color(0.90, 0.89, 0.85))
	_visor_mat.albedo_color = visor_col
	_visor_mat.emission = visor_col
	_iris_mat.albedo_color = visor_col
	_iris_mat.emission = visor_col * 0.72

	match style_id:
		CharacterStyleData.StyleId.BRAWLER:
			_iris_mat.albedo_color = Color(0.18, 0.62, 0.98)
			_iris_mat.emission = Color(0.14, 0.48, 0.85)
		CharacterStyleData.StyleId.SPY:
			_iris_mat.albedo_color = Color(0.24, 0.90, 1.0)
			_iris_mat.emission = Color(0.16, 0.70, 0.92)
		CharacterStyleData.StyleId.ESPER:
			_iris_mat.albedo_color = Color(0.72, 0.36, 1.0)
			_iris_mat.emission = Color(0.55, 0.22, 0.88)
		CharacterStyleData.StyleId.WIND_SAMURAI:
			_iris_mat.albedo_color = Color(0.22, 0.88, 0.82)
			_iris_mat.emission = Color(0.14, 0.68, 0.65)
		_:
			_iris_mat.albedo_color = Color(1.0, 0.72, 0.20)
			_iris_mat.emission = Color(0.90, 0.52, 0.10)

	var pal: Dictionary = HERO_COLOR_SCRIPT.get_mercenary_palette(_active_acc_id)
	if pal.is_empty():
		pal = HERO_COLOR_SCRIPT.get_style_fallback_palette(int(style_id), style_cfg)
	_apply_palette_to_rig_mats(pal)

func _apply_palette_to_rig_mats(pal: Dictionary) -> void:
	var skin_col := pal.get("skin", Color(0.93, 0.74, 0.60)) as Color
	var hair_col := pal.get("hair", Color(0.11, 0.12, 0.18)) as Color
	var hair_hi := pal.get("hair_highlight", Color(0.62, 0.72, 0.92)) as Color
	var primary_col := pal.get("primary", Color(0.22, 0.44, 0.82)) as Color
	var secondary_col := pal.get("secondary", Color(0.16, 0.18, 0.27)) as Color
	var pants_col := pal.get("pants", Color(0.15, 0.18, 0.27)) as Color
	var glove_col := pal.get("glove", skin_col) as Color
	var shoe_col := pal.get("shoe", Color(0.14, 0.14, 0.20)) as Color
	var trim_col := pal.get("trim", Color(0.16, 0.18, 0.26)) as Color
	var rim_col := pal.get("rim", Color(0.74, 0.86, 0.98)) as Color
	var sh_tint := pal.get("shadow_tint", Color(0.52, 0.48, 0.74)) as Color
	var kw_tint := pal.get("key_warm_tint", Color(0.98, 0.94, 0.88)) as Color
	var sb_tint := pal.get("sky_bounce_tint", Color(0.76, 0.86, 1.0)) as Color
	var outline_ink := pal.get("outline_ink", HERO_COLOR_SCRIPT.CLOTH_INDIGO_INK) as Color
	var skin_ink := pal.get("skin_outline_ink", HERO_COLOR_SCRIPT.SKIN_SEPIA_INK) as Color
	var hair_ink := pal.get("hair_outline_ink", HERO_COLOR_SCRIPT.CLOTH_INDIGO_INK) as Color
	var sss_val := float(pal.get("sss_strength", 0.22))
	var ring_val := float(pal.get("angel_ring_strength", 0.54))
	var forearm_skin := float(pal.get("forearm_skin", 0.0))
	var collar_skin := float(pal.get("collar_skin", 0.0))
	var bare_chest := bool(pal.get("bare_chest", false))

	_skin_mat.set_shader_parameter("albedo_color", skin_col)
	_skin_mat.set_shader_parameter("rim_color", skin_col.lightened(0.24))
	_skin_mat.set_shader_parameter("sss_strength", sss_val)
	_skin_mat.next_pass = _get_cached_outline_mat(skin_ink, 0.013)

	_hair_mat.set_shader_parameter("albedo_color", hair_col)
	_hair_mat.set_shader_parameter("rim_color", hair_hi)
	_hair_mat.set_shader_parameter("hair_highlight_tint", hair_hi)
	_hair_mat.set_shader_parameter("hair_angel_ring_strength", ring_val)
	_hair_mat.next_pass = _get_cached_outline_mat(hair_ink, 0.015)

	_primary_mat.set_shader_parameter("albedo_color", primary_col)
	_primary_mat.set_shader_parameter("rim_color", rim_col)
	_primary_mat.set_shader_parameter("sss_strength", sss_val)
	_secondary_mat.set_shader_parameter("albedo_color", secondary_col)
	_secondary_mat.set_shader_parameter("rim_color", rim_col.lerp(secondary_col, 0.35))
	_pants_mat.set_shader_parameter("albedo_color", pants_col)
	_glove_mat.set_shader_parameter("albedo_color", glove_col)
	_shoe_mat.set_shader_parameter("albedo_color", shoe_col)

	for m: ShaderMaterial in [_primary_mat, _secondary_mat, _skin_mat, _hair_mat, _inner_mat, _pants_mat, _glove_mat, _shoe_mat]:
		if m != null:
			m.set_shader_parameter("shadow_tint", sh_tint)
			m.set_shader_parameter("key_warm_tint", kw_tint)
			m.set_shader_parameter("sky_bounce_tint", sb_tint)

	if _primary_outline_mat != null:
		_primary_outline_mat.set_shader_parameter("outline_color", outline_ink)
		_primary_outline_mat.set_shader_parameter("skin_outline_color", skin_ink)
		_primary_outline_mat.set_shader_parameter("surface_albedo_hint", primary_col)
	_secondary_mat.next_pass = _get_cached_outline_mat(HERO_COLOR_SCRIPT.pick_outline_ink_for_color(secondary_col, HERO_COLOR_SCRIPT.SURFACE_CLOTH, pal), 0.016)
	_pants_mat.next_pass = _get_cached_outline_mat(HERO_COLOR_SCRIPT.pick_outline_ink_for_color(pants_col, HERO_COLOR_SCRIPT.SURFACE_CLOTH, pal), 0.016)
	_glove_mat.next_pass = _get_cached_outline_mat(HERO_COLOR_SCRIPT.pick_outline_ink_for_color(glove_col, HERO_COLOR_SCRIPT.SURFACE_SKIN if glove_col == skin_col else HERO_COLOR_SCRIPT.SURFACE_CLOTH, pal), 0.015)
	_shoe_mat.next_pass = _get_cached_outline_mat(HERO_COLOR_SCRIPT.pick_outline_ink_for_color(shoe_col, HERO_COLOR_SCRIPT.SURFACE_CLOTH, pal), 0.016)

	if not _is_vroid_or_external_mesh:
		_sync_glb_region_uniforms(forearm_skin, trim_col, collar_skin, bare_chest)

static func _get_accessory_palette_override(acc_id: int) -> Dictionary:
	return HERO_COLOR_SCRIPT.get_mercenary_palette(acc_id)

static func _get_face_tex_path_for_accessory(acc_id: int) -> String:
	match acc_id:
		CharacterStyleData.AccessoryId.FLAME_GAUNTLET:
			return "res://assets/textures/char/face_ace.png"
		CharacterStyleData.AccessoryId.CYBER_BLADE:
			return "res://assets/textures/char/face_cyber.png"
		CharacterStyleData.AccessoryId.WIND_KATANA:
			return "res://assets/textures/char/face_zoro.png"
		CharacterStyleData.AccessoryId.GRAVITY_HAMMER:
			return "res://assets/textures/char/face_hammer.png"
		CharacterStyleData.AccessoryId.LIGHTNING_CLAW:
			return "res://assets/textures/char/face_sasuke.png"
		CharacterStyleData.AccessoryId.RASENGAN_SCROLL:
			return "res://assets/textures/char/face_naruto.png"
		CharacterStyleData.AccessoryId.RUBBER_FIST:
			return "res://assets/textures/char/face_luffy.png"
		CharacterStyleData.AccessoryId.ADMIRAL_MAGMA:
			return "res://assets/textures/char/face_akainu.png"
		CharacterStyleData.AccessoryId.ADMIRAL_ICE:
			return "res://assets/textures/char/face_aokiji.png"
		CharacterStyleData.AccessoryId.ADMIRAL_LIGHT:
			return "res://assets/textures/char/face_kizaru.png"
		CharacterStyleData.AccessoryId.OP_LAW:
			return "res://assets/textures/char/face_law.png"
		CharacterStyleData.AccessoryId.OP_SHANKS:
			return "res://assets/textures/char/face_shanks.png"
		CharacterStyleData.AccessoryId.OP_KAIDO:
			return "res://assets/textures/char/face_kaido.png"
		CharacterStyleData.AccessoryId.NARUTO_ITACHI:
			return "res://assets/textures/char/face_itachi.png"
		CharacterStyleData.AccessoryId.NARUTO_PAIN:
			return "res://assets/textures/char/face_pain.png"
		CharacterStyleData.AccessoryId.LOL_YASUO:
			return "res://assets/textures/char/face_yasuo.png"
		CharacterStyleData.AccessoryId.LOL_LEESIN:
			return "res://assets/textures/char/face_leesin.png"
		CharacterStyleData.AccessoryId.LOL_ZED:
			return "res://assets/textures/char/face_zed.png"
		CharacterStyleData.AccessoryId.LOL_LUX:
			return "res://assets/textures/char/face_lux.png"
		_:
			return "res://assets/textures/char/face_default_hero.png"

static func _get_face_expr_tex_path(acc_id: int, expr: String, custom_neutral_path: String = "") -> String:
	if expr == "" or expr == "neutral":
		if custom_neutral_path != "":
			return custom_neutral_path
		return _get_face_tex_path_for_accessory(acc_id)
	var hero_key := "generic"
	match acc_id:
		CharacterStyleData.AccessoryId.RUBBER_FIST:
			hero_key = "luffy"
		CharacterStyleData.AccessoryId.OP_KAIDO:
			hero_key = "kaido"
		CharacterStyleData.AccessoryId.LOL_ZED:
			hero_key = "zed"
		CharacterStyleData.AccessoryId.OP_LAW:
			hero_key = "law"
		CharacterStyleData.AccessoryId.LOL_LEESIN:
			hero_key = "leesin"
		CharacterStyleData.AccessoryId.OP_SHANKS:
			hero_key = "shanks"
	return "res://assets/textures/char/expr/expr_%s_%s.png" % [hero_key, expr]

func _update_face_expression(state: int, active_hit_kind: String, attack_phase: String) -> void:
	if _face_patch_mesh_inst == null or _is_vroid_or_external_mesh:
		return
	var target_expr := "neutral"
	if state == 10 or state == 13 or active_hit_kind == "downed" or active_hit_kind == "hard_knockdown":
		target_expr = "downed"
	elif active_hit_kind in ["kneel", "wall_splat", "ground_bounce"]:
		target_expr = "stun"
	elif state == 9 or active_hit_kind in ["light", "heavy", "body_crumple", "low_stagger", "air_hit", "launch", "otg_lift", "knockback"]:
		target_expr = "hit"
	elif state == 8:
		target_expr = "guard"
	elif state == 11 or (state == 4 and attack_phase in ["active", "windup"]):
		target_expr = "attack"
	if target_expr == _cur_face_expr:
		return
	_cur_face_expr = target_expr
	var neutral_override := _custom_neutral_face_path if (_custom_modular_active or _body_morph_id != "") else ""
	var tex_path := _get_face_expr_tex_path(_active_acc_id, target_expr, neutral_override)
	_face_patch_mesh_inst.material_override = RIG_BUILDER.get_cached_face_mat(tex_path)

func _apply_fabric_normal_to_mat(mat: ShaderMaterial) -> void:
	if mat == null:
		return
	var norm_tex := RIG_BUILDER.load_cached_texture(RIG_BUILDER.FABRIC_WEAVE_NORMAL_PATH)
	if norm_tex != null:
		mat.set_shader_parameter("detail_normal_tex", norm_tex)
		mat.set_shader_parameter("use_detail_normal", 1.0)
		mat.set_shader_parameter("detail_normal_scale", 0.022)
		mat.set_shader_parameter("detail_normal_uv_scale", 2.5)

func _apply_cloth_ao_to_mat(mat: ShaderMaterial) -> void:
	if mat == null:
		return
	var ao_tex := RIG_BUILDER.load_cached_texture(CLOTH_PAINTERLY_AO_PATH)
	if ao_tex != null:
		mat.set_shader_parameter("cloth_ao_tex", ao_tex)
		mat.set_shader_parameter("use_cloth_ao", 1.0)
		mat.set_shader_parameter("cloth_ao_strength", 0.88)
		mat.set_shader_parameter("cloth_ao_uv_scale", 2.2)

static func _get_cached_outline_mat(col: Color, width: float = 0.016, albedo_hint: Color = Color(-1.0, 0.0, 0.0)) -> ShaderMaterial:
	var key := "ink:%.3f:%s:%s" % [width, col.to_html(), albedo_hint.to_html()]
	if _rig_static_mat_cache.has(key):
		return _rig_static_mat_cache[key] as ShaderMaterial
	var m := ShaderMaterial.new()
	m.shader = OUTLINE_SHADER
	m.set_shader_parameter("outline_color", col)
	m.set_shader_parameter("skin_outline_color", Color(0.14, 0.07, 0.08, 1.0))
	m.set_shader_parameter("outline_width", width)
	m.set_shader_parameter("distance_scale_strength", 1.0)
	if albedo_hint.r >= 0.0:
		m.set_shader_parameter("surface_albedo_hint", albedo_hint)
		m.set_shader_parameter("albedo_blend", 0.14)
	_rig_static_mat_cache[key] = m
	return m

func _apply_lookdev_to_subtree(node: Node, pal: Dictionary, skip_node: Node = null, ancestor_names: String = "") -> void:
	if node == null or node == skip_node:
		return
	var node_nm: String = String(node.name)
	var next_anc: String = (ancestor_names + " " + node_nm) if ancestor_names != "" else node_nm
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.material_override is ShaderMaterial:
			var sm := mi.material_override as ShaderMaterial
			if sm.shader == TOON_SHADER:
				var raw_alb: Variant = sm.get_shader_parameter("albedo_color")
				var alb: Color = HERO_COLOR_SCRIPT.sanitize_painterly_color(raw_alb as Color if raw_alb is Color else Color(0.5, 0.5, 0.5))
				var surf_type: float = HERO_COLOR_SCRIPT.classify_surface_type(String(mi.name), next_anc, alb, false)
				# Catch hair spikes placed inside hat roots (e.g. LuffyStrawHat) when albedo matches hero hair
				if absf(surf_type - HERO_COLOR_SCRIPT.SURFACE_CLOTH) < 0.1 and pal.has("hair"):
					var hcol: Color = pal["hair"] as Color
					var d_hair: float = absf(alb.r - hcol.r) + absf(alb.g - hcol.g) + absf(alb.b - hcol.b)
					var anc_l: String = next_anc.to_lower()
					if d_hair < 0.22 and (anc_l.contains("hat") or anc_l.contains("head")) and alb.r < 0.25 and alb.g < 0.25 and alb.b < 0.25:
						surf_type = HERO_COLOR_SCRIPT.SURFACE_HAIR

				sm.set_shader_parameter("albedo_color", alb)
				sm.set_shader_parameter("material_surface_type", surf_type)
				if pal.has("shadow_tint"):
					sm.set_shader_parameter("shadow_tint", pal["shadow_tint"])
				if pal.has("key_warm_tint"):
					sm.set_shader_parameter("key_warm_tint", pal["key_warm_tint"])
				if pal.has("sky_bounce_tint"):
					sm.set_shader_parameter("sky_bounce_tint", pal["sky_bounce_tint"])

				var old_rim: Variant = sm.get_shader_parameter("rim_strength")
				var rim_f: float = float(old_rim) if old_rim != null else 0.18
				if absf(surf_type - HERO_COLOR_SCRIPT.SURFACE_SKIN) < 0.35:
					sm.set_shader_parameter("specular_strength", 0.0)
					sm.set_shader_parameter("rim_strength", minf(rim_f, 0.08))
					sm.set_shader_parameter("sss_strength", float(pal.get("sss_strength", 0.22)))
					sm.set_shader_parameter("use_cloth_ao", 0.0)
				elif absf(surf_type - HERO_COLOR_SCRIPT.SURFACE_HAIR) < 0.35:
					sm.set_shader_parameter("specular_strength", 0.0)
					sm.set_shader_parameter("rim_strength", minf(rim_f, 0.16))
					sm.set_shader_parameter("hair_angel_ring_strength", float(pal.get("angel_ring_strength", 0.54)))
					var h_hi := pal.get("hair_highlight", alb.lightened(0.38)) as Color
					sm.set_shader_parameter("hair_highlight_tint", h_hi)
					sm.set_shader_parameter("rim_color", h_hi)
					sm.set_shader_parameter("use_cloth_ao", 0.0)
				elif absf(surf_type - HERO_COLOR_SCRIPT.SURFACE_METAL) < 0.35:
					sm.set_shader_parameter("specular_strength", 0.88)
					sm.set_shader_parameter("rim_strength", minf(rim_f, 0.26))
					sm.set_shader_parameter("use_cloth_ao", 0.0)
				else:
					sm.set_shader_parameter("specular_strength", 0.05)
					sm.set_shader_parameter("rim_strength", minf(rim_f, 0.15))
					sm.set_shader_parameter("rim_color", alb.lightened(0.28))
					_apply_cloth_ao_to_mat(sm)

				if sm.next_pass is ShaderMaterial:
					var np := sm.next_pass as ShaderMaterial
					if np.shader == OUTLINE_SHADER:
						var ow: Variant = np.get_shader_parameter("outline_width")
						var ow_f := float(ow) if ow != null else 0.015
						if ow_f > 0.0005:
							var ink := HERO_COLOR_SCRIPT.pick_outline_ink_for_color(alb, surf_type, pal)
							sm.next_pass = _get_cached_outline_mat(ink, ow_f, alb)
	for ch in node.get_children():
		_apply_lookdev_to_subtree(ch, pal, skip_node, next_anc)

func apply_style_visuals(style_id: CharacterStyleData.StyleId, style_cfg: Dictionary) -> void:
	build()
	_saved_style_id = style_id
	_saved_style_cfg = style_cfg.duplicate()
	_apply_style_uniforms_only(style_id, style_cfg)

	if _built_ornament_style_id == int(style_id) and _ornament_is_glb == _use_glb_model and style_ornament_root.get_child_count() > 0:
		return
	_built_ornament_style_id = int(style_id)
	_ornament_is_glb = _use_glb_model

	for c in style_ornament_root.get_children():
		style_ornament_root.remove_child(c)
		c.queue_free()

	if _use_glb_model:
		if not _is_vroid_or_external_mesh:
			_build_glb_anime_face_and_hair(style_id)
	_disable_shadows_recursive(style_ornament_root)

func trigger_hit_flash(duration: float = 0.05) -> void:
	_hit_flash_timer = clampf(duration, 0.0, 0.055)
	_apply_flash_state(true)

func set_frozen(active: bool) -> void:
	var val: float = 1.0 if active else 0.0
	for m in _toon_mats:
		m.set_shader_parameter("freeze_amount", val)
	for mm in _modular_toon_mats:
		if is_instance_valid(mm):
			mm.set_shader_parameter("freeze_amount", val)
	for am in _awakening_fx_mats:
		if is_instance_valid(am):
			am.set_shader_parameter("freeze_amount", val)

func set_invincible_alpha(alpha: float) -> void:
	_invincible_alpha_last = alpha
	for m in _toon_mats:
		m.set_shader_parameter("alpha_val", alpha)
	for mm in _modular_toon_mats:
		if is_instance_valid(mm):
			mm.set_shader_parameter("alpha_val", alpha)

func set_hit_reaction(kind: String, local_hit_dir: Vector3 = Vector3(0.0, 0.0, -1.0), intensity: float = 1.0) -> void:
	var norm_kind: String = MOTION_CHOREOGRAPHER.normalize_hit_kind(kind)
	if norm_kind == "":
		_hit_reaction_kind = ""
		_hit_reaction_timer = 0.0
		_hit_reaction_duration = 0.0
		_hit_reaction_restart = false
		return

	_hit_reaction_kind = norm_kind
	match norm_kind:
		"light":
			_hit_reaction_duration = 0.24
		"body_crumple":
			_hit_reaction_duration = 0.42
		"low_stagger":
			_hit_reaction_duration = 0.36
		"air_hit":
			_hit_reaction_duration = 0.38
		"heavy":
			_hit_reaction_duration = 0.46
		"kneel":
			_hit_reaction_duration = 0.78
		"downed", "hard_knockdown":
			_hit_reaction_duration = 0.72
		"launch":
			_hit_reaction_duration = 0.72
		"otg_lift":
			_hit_reaction_duration = 0.56
		"knockback":
			_hit_reaction_duration = 0.62
		"wall_splat":
			_hit_reaction_duration = 0.56
		"ground_bounce":
			_hit_reaction_duration = 0.54
		"screw_spin":
			_hit_reaction_duration = 0.44
		"screw_slide":
			_hit_reaction_duration = 0.58
		"escape_backflip":
			_hit_reaction_duration = 0.36
		"escape_tech_stand":
			_hit_reaction_duration = 0.24
		_:
			_hit_reaction_duration = 0.34
	_hit_reaction_timer = _hit_reaction_duration
	_hit_reaction_dir = local_hit_dir.normalized() if local_hit_dir.length_squared() > 0.001 else Vector3(0.0, 0.0, -1.0)
	_hit_reaction_intensity = clampf(intensity, 0.35, 2.2)
	_hit_reaction_restart = true
	if _choreographer != null:
		_choreographer.notify_hit_reaction()

func set_active_attack_context(contact_limb: String, hit_zone: String = "") -> void:
	if _choreographer != null:
		_choreographer.active_contact_limb = contact_limb
		_choreographer.active_hit_zone = hit_zone

func _find_rig_bone(def_name: String) -> int:
	if _skeleton == null:
		return -1
	var bi := _skeleton.find_bone(def_name)
	if bi >= 0:
		return bi
	var jbip: String = str(MODULAR_ASSEMBLER.DEF_TO_JBIP_MAP.get(def_name, ""))
	if jbip != "":
		return _skeleton.find_bone(jbip)
	return -1

func _get_knee_bone_global_transform(is_right: bool) -> Transform3D:
	if _skeleton != null and _skeleton.is_inside_tree():
		var b_name := "DEF-shin.R" if is_right else "DEF-shin.L"
		var bi := _find_rig_bone(b_name)
		if bi >= 0:
			var g_xf := _skeleton.global_transform * _skeleton.get_bone_global_pose(bi)
			return g_xf
	var fallback: Node3D = right_knee_pivot if is_right else left_knee_pivot
	return _safe_node_global_transform(fallback)

func get_attack_emit_transform(socket_name: String = "right_hand") -> Transform3D:
	if body_pivot == null:
		return global_transform if is_inside_tree() else transform

	# Dedicated Awakening rig sockets when human rig is hidden or replaced
	if (_awakening_hide_human or _awakening_replace_human) and not _awakening_anim_parts.is_empty():
		var awk_xf: Variant = _get_awakening_emit_transform(socket_name)
		if awk_xf is Transform3D:
			return awk_xf as Transform3D

	match socket_name:
		"left_hand":
			if _left_hand_bone_attach != null:
				_left_hand_bone_attach.on_skeleton_update()
			var lh_node: Node3D = left_hand_attach if left_hand_attach != null else left_elbow_pivot
			return _safe_node_global_transform(lh_node)
		"left_weapon_tip":
			if _left_hand_bone_attach != null:
				_left_hand_bone_attach.on_skeleton_update()
			var lwt_base: Node3D = left_hand_attach if left_hand_attach != null else left_elbow_pivot
			return _safe_node_global_transform(lwt_base) * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, _cached_left_weapon_tip_z))
		"right_foot":
			if _right_foot_bone_attach != null:
				_right_foot_bone_attach.on_skeleton_update()
			var rf_node: Node3D = right_foot_attach if right_foot_attach != null else right_knee_pivot
			return _safe_node_global_transform(rf_node)
		"left_foot":
			if _left_foot_bone_attach != null:
				_left_foot_bone_attach.on_skeleton_update()
			var lf_node: Node3D = left_foot_attach if left_foot_attach != null else left_knee_pivot
			return _safe_node_global_transform(lf_node)
		"right_knee":
			return _get_knee_bone_global_transform(true)
		"left_knee":
			return _get_knee_bone_global_transform(false)
		"weapon_tip":
			if _right_hand_bone_attach != null:
				_right_hand_bone_attach.on_skeleton_update()
			var wt_base: Node3D = right_hand_attach if right_hand_attach != null else right_elbow_pivot
			return _safe_node_global_transform(wt_base) * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, _cached_weapon_tip_z))
		"mouth":
			if _awakening_hide_human and _awakening_anim_parts.has("breath_core"):
				var bc := _awakening_anim_parts["breath_core"] as Node3D
				if is_instance_valid(bc):
					return _safe_node_global_transform(bc)
			if _head_bone_attach != null:
				_head_bone_attach.on_skeleton_update()
				return _safe_node_global_transform(_head_bone_attach) * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.055, 0.14))
			return _safe_node_global_transform(head_pivot) * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.125, 0.21))
		"chest":
			if _chest_bone_attach != null:
				_chest_bone_attach.on_skeleton_update()
				return _safe_node_global_transform(_chest_bone_attach) * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.05, 0.16))
			return _safe_node_global_transform(torso_pivot) * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.28, 0.22))
		_:
			if _right_hand_bone_attach != null:
				_right_hand_bone_attach.on_skeleton_update()
			var rh_node: Node3D = right_hand_attach if right_hand_attach != null else right_elbow_pivot
			return _safe_node_global_transform(rh_node)

func _resolve_cached_limb_bone_idx(key: String, candidates: PackedStringArray) -> int:
	if _skeleton == null:
		return -1
	if _limb_pair_cache_skel != _skeleton:
		_limb_pair_cache_skel = _skeleton
		_limb_pair_bone_idx.clear()
	if _limb_pair_bone_idx.has(key):
		return int(_limb_pair_bone_idx[key])
	var bn := _find_bone_name(_skeleton, candidates)
	var bi := _skeleton.find_bone(bn) if bn != "" else -1
	_limb_pair_bone_idx[key] = bi
	return bi

func _get_skeleton_bone_world_pos(bone_idx: int) -> Vector3:
	if _skeleton == null or bone_idx < 0 or bone_idx >= _skeleton.get_bone_count():
		return Vector3(INF, INF, INF)
	var sk_xf := _skeleton.global_transform if _skeleton.is_inside_tree() else _skeleton.transform
	return (sk_xf * _skeleton.get_bone_global_pose(bone_idx)).origin

## Returns real 3D [proximal_joint_world, distal_tip_world] directly from Skeleton3D.get_bone_global_pose()
## for 1:1 bone-tracked cel ribbon trails & exact 3D contact-point hit impacts.
func get_limb_bone_pair_world(socket_name: String = "right_hand") -> Array[Vector3]:
	if body_pivot == null:
		var o := global_position if is_inside_tree() else position
		return [o, o + Vector3(0.0, 0.24, 0.0)]

	# Awakening animal/giant rigs use dedicated transform sockets
	if (_awakening_hide_human or _awakening_replace_human) and not _awakening_anim_parts.is_empty():
		var axf := get_attack_emit_transform(socket_name)
		var adir := (-axf.basis.z).normalized() if axf.basis.z.length_squared() > 0.0001 else Vector3.FORWARD
		return [axf.origin - adir * 0.24, axf.origin + adir * 0.32]

	# Weapon tip pairs: [Hand world pos, WeaponTip world pos]
	if socket_name == "weapon_tip" or socket_name == "left_weapon_tip":
		var is_left_w := (socket_name == "left_weapon_tip")
		var hand_xf := get_attack_emit_transform("left_hand" if is_left_w else "right_hand")
		var tip_xf := get_attack_emit_transform(socket_name)
		var b_p := hand_xf.origin
		var t_p := tip_xf.origin
		if b_p.is_finite() and t_p.is_finite():
			if b_p.distance_squared_to(t_p) < 0.04:
				var w_fwd := (-hand_xf.basis.z).normalized() if hand_xf.basis.z.length_squared() > 0.0001 else Vector3.FORWARD
				t_p = b_p + w_fwd * 0.95
			return [b_p, t_p]

	# Direct Skeleton3D bone-pair sampling (handles DEF-*, J_Bip_*, mixamorig_*, mixamorig:*, Humanoid)
	if _skeleton != null and _skeleton.is_inside_tree():
		match socket_name:
			"right_hand":
				var fa_i := _resolve_cached_limb_bone_idx("fa_r", RIGHT_FOREARM_BONE_CANDIDATES)
				var h_i := _resolve_cached_limb_bone_idx("h_r", RIGHT_HAND_BONE_CANDIDATES)
				if fa_i >= 0 and h_i >= 0:
					var prox := _get_skeleton_bone_world_pos(fa_i)
					var hand_p := _get_skeleton_bone_world_pos(h_i)
					if prox.is_finite() and hand_p.is_finite():
						var h_dir := (hand_p - prox)
						var h_n := h_dir.normalized() if h_dir.length_squared() > 0.0004 else Vector3.FORWARD
						return [prox, hand_p + h_n * 0.14]
			"left_hand":
				var fa_i := _resolve_cached_limb_bone_idx("fa_l", LEFT_FOREARM_BONE_CANDIDATES)
				var h_i := _resolve_cached_limb_bone_idx("h_l", LEFT_HAND_BONE_CANDIDATES)
				if fa_i >= 0 and h_i >= 0:
					var prox := _get_skeleton_bone_world_pos(fa_i)
					var hand_p := _get_skeleton_bone_world_pos(h_i)
					if prox.is_finite() and hand_p.is_finite():
						var h_dir := (hand_p - prox)
						var h_n := h_dir.normalized() if h_dir.length_squared() > 0.0004 else Vector3.FORWARD
						return [prox, hand_p + h_n * 0.14]
			"right_foot":
				var sh_i := _resolve_cached_limb_bone_idx("sh_r", RIGHT_SHIN_BONE_CANDIDATES)
				var f_i := _resolve_cached_limb_bone_idx("f_r", RIGHT_FOOT_BONE_CANDIDATES)
				var t_i := _resolve_cached_limb_bone_idx("t_r", RIGHT_TOE_BONE_CANDIDATES)
				if sh_i >= 0 and (f_i >= 0 or t_i >= 0):
					var prox := _get_skeleton_bone_world_pos(sh_i)
					var foot_p := _get_skeleton_bone_world_pos(f_i if f_i >= 0 else t_i)
					var toe_p := _get_skeleton_bone_world_pos(t_i) if t_i >= 0 else foot_p
					if prox.is_finite() and foot_p.is_finite():
						var toe_dir := (toe_p - foot_p) if (t_i >= 0 and toe_p.is_finite() and toe_p.distance_squared_to(foot_p) > 0.0004) else (foot_p - prox)
						var t_n := toe_dir.normalized() if toe_dir.length_squared() > 0.0004 else Vector3.FORWARD
						var base_tip := toe_p if (t_i >= 0 and toe_p.is_finite()) else foot_p
						return [prox, base_tip + t_n * 0.16]
			"left_foot":
				var sh_i := _resolve_cached_limb_bone_idx("sh_l", LEFT_SHIN_BONE_CANDIDATES)
				var f_i := _resolve_cached_limb_bone_idx("f_l", LEFT_FOOT_BONE_CANDIDATES)
				var t_i := _resolve_cached_limb_bone_idx("t_l", LEFT_TOE_BONE_CANDIDATES)
				if sh_i >= 0 and (f_i >= 0 or t_i >= 0):
					var prox := _get_skeleton_bone_world_pos(sh_i)
					var foot_p := _get_skeleton_bone_world_pos(f_i if f_i >= 0 else t_i)
					var toe_p := _get_skeleton_bone_world_pos(t_i) if t_i >= 0 else foot_p
					if prox.is_finite() and foot_p.is_finite():
						var toe_dir := (toe_p - foot_p) if (t_i >= 0 and toe_p.is_finite() and toe_p.distance_squared_to(foot_p) > 0.0004) else (foot_p - prox)
						var t_n := toe_dir.normalized() if toe_dir.length_squared() > 0.0004 else Vector3.FORWARD
						var base_tip := toe_p if (t_i >= 0 and toe_p.is_finite()) else foot_p
						return [prox, base_tip + t_n * 0.16]
			_:
				var fa_d := _resolve_cached_limb_bone_idx("fa_r", RIGHT_FOREARM_BONE_CANDIDATES)
				var h_d := _resolve_cached_limb_bone_idx("h_r", RIGHT_HAND_BONE_CANDIDATES)
				if fa_d >= 0 and h_d >= 0:
					var prox := _get_skeleton_bone_world_pos(fa_d)
					var hand_p := _get_skeleton_bone_world_pos(h_d)
					if prox.is_finite() and hand_p.is_finite():
						var h_dir := (hand_p - prox)
						var h_n := h_dir.normalized() if h_dir.length_squared() > 0.0004 else Vector3.FORWARD
						return [prox, hand_p + h_n * 0.14]

	# Fallback when primitive rig is active (no Skeleton3D)
	var fxf := get_attack_emit_transform(socket_name)
	var f_prox := fxf.origin - fxf.basis.y * 0.24
	var f_dist := fxf.origin + fxf.basis.z * 0.22
	return [f_prox, f_dist]

func _get_awakening_emit_transform(socket_name: String) -> Variant:
	var p := _awakening_anim_parts
	if _awakening_form == "kurama_9tails":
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
			return _safe_node_global_transform(k_node) * Transform3D(Basis.IDENTITY, k_off)
	elif _awakening_form == "susanoo" or p.has("totsuka"):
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
			return _safe_node_global_transform(s_node) * Transform3D(Basis.IDENTITY, s_off)
	elif _awakening_form == "kaido_dragon":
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
			return _safe_node_global_transform(d_node) * Transform3D(Basis.IDENTITY, d_off)
	elif _awakening_form == "kaido_hybrid":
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
			return _safe_node_global_transform(h_node) * Transform3D(Basis.IDENTITY, h_off)
	elif _awakening_replace_human:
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
			return _safe_node_global_transform(r_node) * Transform3D(Basis.IDENTITY, r_off)
	return null

func _safe_node_global_transform(node: Node3D) -> Transform3D:
	if node == null:
		return global_transform if is_inside_tree() else transform
	if node.is_inside_tree():
		return node.global_transform
	var xform := Transform3D.IDENTITY
	var cur: Node = node
	while cur != null and cur is Node3D:
		var c3 := cur as Node3D
		xform = Transform3D(c3.basis, c3.position) * xform
		if cur == self:
			break
		cur = cur.get_parent()
	return xform

func set_contact_fit_target(
	active: bool,
	world_point: Vector3 = Vector3.ZERO,
	surface: float = 0.13,
	contact_limb: String = "",
	victim_origin: Vector3 = Vector3.ZERO,
	min_torso_sep: float = 0.0
) -> void:
	_contact_fit_active = active
	_contact_fit_point = world_point
	_contact_fit_surface = surface
	_contact_fit_limb = contact_limb
	_contact_victim_origin = victim_origin
	_contact_min_torso_sep = min_torso_sep

# World-space anatomical aim point for a hit zone on THIS fighter (used by attackers for contact-fit).
func get_hit_zone_world_point(zone: String) -> Vector3:
	var base := global_position + Vector3(0.0, 1.0, 0.0)
	if _skeleton == null or not _skeleton.is_inside_tree():
		return base
	var names: PackedStringArray
	match zone:
		"head":
			names = PackedStringArray(["DEF-head", "DEF-neck"])
		"low":
			names = PackedStringArray(["DEF-foot.L", "DEF-foot.R", "DEF-shin.L", "DEF-shin.R"])
		"launcher":
			names = PackedStringArray(["DEF-spine.002", "DEF-spine.003"])
		"slam":
			names = PackedStringArray(["DEF-spine.002", "DEF-spine.003"])
		_:
			names = PackedStringArray(["DEF-spine.001", "DEF-spine.002"])
	var acc := Vector3.ZERO
	var cnt := 0
	for n in names:
		var bi := _find_rig_bone(n)
		if bi >= 0:
			acc += (_skeleton.global_transform * _skeleton.get_bone_global_pose(bi)).origin
			cnt += 1
	return acc / float(cnt) if cnt > 0 else base

func _contact_limb_bone(limb: String) -> int:
	if _skeleton == null:
		return -1
	var use_toe_tip: bool = (_choreographer != null and _choreographer.active_hit_zone == "launcher")
	match limb:
		"left_hand":
			return _find_rig_bone("DEF-hand.L")
		"right_hand":
			return _find_rig_bone("DEF-hand.R")
		"left_foot":
			if use_toe_tip:
				var tl := _find_rig_bone("DEF-toe.L")
				if tl >= 0:
					return tl
			return _find_rig_bone("DEF-foot.L")
		"right_foot":
			if use_toe_tip:
				var tr := _find_rig_bone("DEF-toe.R")
				if tr >= 0:
					return tr
			return _find_rig_bone("DEF-foot.R")
		"left_knee":
			return _find_rig_bone("DEF-shin.L")
		"right_knee":
			return _find_rig_bone("DEF-shin.R")
	return -1

func _ensure_leg_ik_bones() -> bool:
	if _skeleton == null:
		return false
	if _leg_ik_bound_skel == _skeleton and _leg_ik_bones.size() == 8:
		return _leg_ik_bones[0] >= 0 and _leg_ik_bones[4] >= 0
	_leg_ik_bound_skel = _skeleton
	_leg_ik_bones = PackedInt32Array()
	for n in ["DEF-thigh.L", "DEF-shin.L", "DEF-foot.L", "DEF-toe.L", "DEF-thigh.R", "DEF-shin.R", "DEF-foot.R", "DEF-toe.R"]:
		_leg_ik_bones.append(_find_rig_bone(n))
	if _leg_ik_bones[2] >= 0 and _leg_ik_bones[3] >= 0:
		var fr: Vector3 = _skeleton.get_bone_global_rest(_leg_ik_bones[2]).origin
		var tr: Vector3 = _skeleton.get_bone_global_rest(_leg_ik_bones[3]).origin
		_plant_ankle_dy_sk = clampf(fr.y - tr.y, 0.05, 0.16)
	return _leg_ik_bones[0] >= 0 and _leg_ik_bones[4] >= 0

func _bone_world(bi: int) -> Vector3:
	return (_skeleton.global_transform * _skeleton.get_bone_global_pose(bi)).origin

# Pre-multiply a bone's skeleton-space rotation by r (about its own origin) while keeping its parent intact.
func _rotate_bone_global(bi: int, r: Quaternion) -> void:
	var pi := _skeleton.get_bone_parent(bi)
	var pq := Quaternion.IDENTITY
	if pi >= 0:
		pq = _skeleton.get_bone_global_pose(pi).basis.orthonormalized().get_rotation_quaternion()
	var lq: Quaternion = _skeleton.get_bone_pose_rotation(bi)
	_skeleton.set_bone_pose_rotation(bi, (pq.inverse() * r * pq * lq).normalized())

static func _arc_quat(from_v: Vector3, to_v: Vector3) -> Quaternion:
	if from_v.length_squared() < 1e-8 or to_v.length_squared() < 1e-8:
		return Quaternion.IDENTITY
	var a := from_v.normalized()
	var b := to_v.normalized()
	if a.dot(b) > 0.99999:
		return Quaternion.IDENTITY
	if a.dot(b) < -0.9999:
		var ax := a.cross(Vector3.UP)
		if ax.length_squared() < 1e-6:
			ax = a.cross(Vector3.RIGHT)
		return Quaternion(ax.normalized(), PI)
	return Quaternion(a, b)

# Rotate bone `bi` about its origin so its child `ci` reaches world height `target_y` (keeps horizontal heading & length).
func _aim_segment_to_world_height(bi: int, ci: int, target_y: float, blend: float = 1.0, fallback_dir: Vector3 = Vector3.ZERO) -> void:
	if bi < 0 or ci < 0 or blend <= 0.001:
		return
	var sk_xf: Transform3D = _skeleton.global_transform
	var p_sk: Vector3 = _skeleton.get_bone_global_pose(bi).origin
	var c_sk: Vector3 = _skeleton.get_bone_global_pose(ci).origin
	var p_w: Vector3 = sk_xf * p_sk
	var c_w: Vector3 = sk_xf * c_sk
	var seg: Vector3 = c_w - p_w
	var seg_len: float = seg.length()
	if seg_len < 0.01:
		return
	var dy: float = clampf(lerpf(c_w.y, target_y, blend) - p_w.y, -seg_len * 0.995, seg_len * 0.995)
	var hz := Vector3(seg.x, 0.0, seg.z)
	if hz.length_squared() < 1e-5:
		hz = fallback_dir if fallback_dir.length_squared() > 1e-5 else global_transform.basis.z
		hz.y = 0.0
	var dest_w: Vector3 = p_w + hz.normalized() * sqrt(maxf(0.0, seg_len * seg_len - dy * dy)) + Vector3(0.0, dy, 0.0)
	var dest_sk: Vector3 = sk_xf.affine_inverse() * dest_w
	_rotate_bone_global(bi, _arc_quat(c_sk - p_sk, dest_sk - p_sk))

# Analytic two-bone (thigh/shin) IK in skeleton space toward a world-space ankle target; knee bends in its current plane.
func _solve_leg_two_bone(th: int, sh: int, ft: int, target_w: Vector3, blend: float) -> void:
	if th < 0 or sh < 0 or ft < 0 or blend <= 0.001:
		return
	var sk_xf: Transform3D = _skeleton.global_transform
	var foot_gq: Quaternion = _skeleton.get_bone_global_pose(ft).basis.orthonormalized().get_rotation_quaternion()
	var h: Vector3 = _skeleton.get_bone_global_pose(th).origin
	var k: Vector3 = _skeleton.get_bone_global_pose(sh).origin
	var a: Vector3 = _skeleton.get_bone_global_pose(ft).origin
	var t_sk: Vector3 = sk_xf.affine_inverse() * target_w
	t_sk = a.lerp(t_sk, clampf(blend, 0.0, 1.0))
	var l1: float = h.distance_to(k)
	var l2: float = k.distance_to(a)
	var to_t: Vector3 = t_sk - h
	if to_t.length_squared() < 1e-6 or l1 < 0.01 or l2 < 0.01:
		return
	var d: float = clampf(to_t.length(), absf(l1 - l2) + 0.004, l1 + l2 - 0.004)
	var u: Vector3 = to_t.normalized()
	var pole: Vector3 = (k - h) - u * (k - h).dot(u)
	if pole.length_squared() < 0.0004:
		var fwd_sk := Vector3(0.0, 0.25, 1.0)
		pole = fwd_sk - u * fwd_sk.dot(u)
		if pole.length_squared() < 1e-6:
			return
	pole = pole.normalized()
	var ca: float = (l1 * l1 - l2 * l2 + d * d) / (2.0 * d)
	var hgt: float = sqrt(maxf(0.0, l1 * l1 - ca * ca))
	var k2: Vector3 = h + u * ca + pole * hgt
	_rotate_bone_global(th, _arc_quat(k - h, k2 - h))
	var kn: Vector3 = _skeleton.get_bone_global_pose(sh).origin
	var an: Vector3 = _skeleton.get_bone_global_pose(ft).origin
	_rotate_bone_global(sh, _arc_quat(an - kn, (h + u * d) - kn))
	# Keep the foot's prior world orientation (no ankle snapping from the knee correction).
	var shq: Quaternion = _skeleton.get_bone_global_pose(sh).basis.orthonormalized().get_rotation_quaternion()
	_skeleton.set_bone_pose_rotation(ft, (shq.inverse() * foot_gq).normalized())

func _plant_ankle_height_w() -> float:
	var sy: float = _skeleton.global_transform.basis.get_scale().y
	return 0.042 + _plant_ankle_dy_sk * sy

# Contact-fit: slide the body along its facing so the strike limb meets the victim's hit-zone surface
# while guaranteeing attacker head/chest NEVER penetrates into the victim's torso.
func _apply_contact_fit(fit_w: float, max_fwd: float, attack_phase: String, phase_prog: float) -> void:
	last_contact_gap = -1.0
	var desired_z: float = 0.0
	var fwd: Vector3 = global_transform.basis.z
	fwd.y = 0.0
	var has_fwd: bool = fwd.length_squared() > 1e-6
	if has_fwd:
		fwd = fwd.normalized()
	if _contact_fit_active and fit_w > 0.001 and _skeleton != null and has_fwd:
		var bi := _contact_limb_bone(_contact_fit_limb)
		if bi >= 0:
			var c_w: Vector3 = _bone_world(bi)
			var gap: float = (_contact_fit_point - c_w).dot(fwd) - _contact_fit_surface
			last_contact_gap = gap
			desired_z = clampf(gap, -0.34, max_fwd) * clampf(fit_w, 0.0, 1.0)
			if attack_phase == "active":
				_fit_hold_z = desired_z
	if desired_z == 0.0 and attack_phase == "recovery" and absf(_fit_hold_z) > 0.001:
		desired_z = _fit_hold_z * clampf(1.0 - phase_prog * 1.35, 0.0, 1.0)
	elif desired_z == 0.0 and attack_phase != "active":
		_fit_hold_z = 0.0
	# Torso/head non-penetration cap during active & recovery frames:
	if _contact_min_torso_sep > 0.01 and _skeleton != null and has_fwd and attack_phase in ["active", "recovery"]:
		var max_front_proj: float = _contact_victim_origin.dot(fwd) - _contact_min_torso_sep
		var cur_front_proj: float = -1e9
		for t_bn in ["DEF-spine.003", "DEF-head", "DEF-spine.002"]:
			var t_bi := _find_rig_bone(t_bn)
			if t_bi >= 0:
				cur_front_proj = maxf(cur_front_proj, _bone_world(t_bi).dot(fwd))
		if cur_front_proj > -1e8 and (cur_front_proj + desired_z) > max_front_proj:
			desired_z -= (cur_front_proj + desired_z) - max_front_proj
			desired_z = maxf(desired_z, -0.45)
	if absf(desired_z) > 0.0005:
		body_pivot.position.z += desired_z
		_applied_fit_z = desired_z
	last_contact_fit_shift = desired_z

# Ground-contact leg pass (runs BEFORE safety floor clamp so crouched sweeps & kneels keep exact pelvis height).
func _apply_ground_contact_legs(mode_l: int, mode_r: int, h_l: float, h_r: float, w: float) -> void:
	if w <= 0.001 or (mode_l == LEG_IK_NONE and mode_r == LEG_IK_NONE):
		return
	if not _ensure_leg_ik_bones():
		return
	var floor_y: float = global_position.y
	var w_c: float = clampf(w, 0.0, 1.0)
	var fwd_w: Vector3 = global_transform.basis.z
	fwd_w.y = 0.0
	if fwd_w.length_squared() < 1e-6:
		fwd_w = Vector3.BACK
	else:
		fwd_w = fwd_w.normalized()
	# 1) Kneel: drop/raise the whole body so the kneeling knee joint rests cleanly on the floor.
	var kneel_side: int = 0 if mode_l == LEG_IK_KNEEL else (4 if mode_r == LEG_IK_KNEEL else -1)
	if kneel_side >= 0:
		var knee_w: Vector3 = _bone_world(_leg_ik_bones[kneel_side + 1])
		var knee_floor_h: float = 0.068 * _skeleton.global_transform.basis.get_scale().y
		var dy: float = clampf((floor_y + knee_floor_h) - knee_w.y, -0.62, 0.30) * w_c
		body_pivot.position.y += dy
		_applied_kneel_dy = dy
	var plant_h: float = _plant_ankle_height_w()
	for side in [0, 4]:
		var mode: int = mode_l if side == 0 else mode_r
		var h_extra: float = h_l if side == 0 else h_r
		var th: int = _leg_ik_bones[side]
		var sh: int = _leg_ik_bones[side + 1]
		var ft: int = _leg_ik_bones[side + 2]
		var toe: int = _leg_ik_bones[side + 3]
		match mode:
			LEG_IK_PLANT:
				var a_w: Vector3 = _bone_world(ft)
				var tgt_y: float = floor_y + plant_h + maxf(0.0, h_extra)
				_solve_leg_two_bone(th, sh, ft, Vector3(a_w.x, tgt_y, a_w.z), w_c)
				if toe >= 0:
					_aim_segment_to_world_height(ft, toe, floor_y + 0.042, w_c, fwd_w)
			LEG_IK_HEIGHT:
				var tgt_y2: float = floor_y + maxf(0.06, h_extra)
				_aim_segment_to_world_height(th, ft, tgt_y2, w_c, fwd_w)
				if toe >= 0:
					_aim_segment_to_world_height(ft, toe, floor_y + maxf(0.044, h_extra - 0.038), w_c, fwd_w)
			LEG_IK_KNEEL:
				# Shin lies horizontally back along the floor (NO floating runner foot!) with toes resting on floor.
				_aim_segment_to_world_height(sh, ft, floor_y + maxf(0.088, h_extra), w_c, -fwd_w)
				if toe >= 0:
					_aim_segment_to_world_height(ft, toe, floor_y + 0.042, w_c, -fwd_w)

func _sync_bone_attachments() -> void:
	if _modular_v3_active and _modular_assembler != null:
		_modular_assembler.sync_sockets()
	if _head_bone_attach != null:
		_head_bone_attach.on_skeleton_update()
	if _chest_bone_attach != null:
		_chest_bone_attach.on_skeleton_update()
	if _hips_bone_attach != null:
		_hips_bone_attach.on_skeleton_update()
	if _right_hand_bone_attach != null:
		_right_hand_bone_attach.on_skeleton_update()
	if _left_hand_bone_attach != null:
		_left_hand_bone_attach.on_skeleton_update()
	if _right_foot_bone_attach != null:
		_right_foot_bone_attach.on_skeleton_update()
	if _left_foot_bone_attach != null:
		_left_foot_bone_attach.on_skeleton_update()

func sync_hit_seq(seq: int) -> void:
	_last_synced_fighter_hit_seq = seq
	_last_synced_fighter_hit_kind = _hit_reaction_kind

func apply_active_emote(emote_id: String, elapsed: float, delta: float = 0.016) -> Dictionary:
	if body_pivot == null:
		return {"ok": false, "reason": "no_body_pivot"}
	_anim_time += delta
	if _hit_flash_timer > 0.0:
		_hit_flash_timer -= delta
		if _hit_flash_timer <= 0.0:
			_apply_flash_state(false)
	if absf(_applied_fit_z) > 0.0:
		body_pivot.position.z -= _applied_fit_z
		_applied_fit_z = 0.0
	if absf(_applied_kneel_dy) > 0.0:
		body_pivot.position.y -= _applied_kneel_dy
		_applied_kneel_dy = 0.0
	return EMOTE_ANIMATOR.apply_emote_pose(self, emote_id, elapsed, delta, _body_morph_id)

func reset_active_emote() -> void:
	EMOTE_ANIMATOR.reset_emote_pose(self)

func update_pose(
	delta: float,
	state: int,
	is_on_floor: bool,
	move_speed_ratio: float,
	attack_phase: String,
	attack_id: String,
	attack_progress: float,
	weapon_archetype: String = "fist",
	phase_progress: float = 0.0,
	motion_style: String = "",
	combo_step: int = 0
) -> void:
	if body_pivot == null:
		return
	_anim_time += delta

	if _hit_flash_timer > 0.0:
		_hit_flash_timer -= delta
		if _hit_flash_timer <= 0.0:
			_apply_flash_state(false)

	var fighter: Node = _resolve_fighter_owner()
	var eff_attack_phase: String = attack_phase
	var eff_phase_prog: float = phase_progress
	var tel_hit_kind: String = ""
	var tel_hit_seq: int = -1
	var tel_hit_state: int = 0
	var tel_hit_sub: String = ""
	var tel_bound_compress: float = 0.0
	var tel_wakeup_invul: bool = (_invincible_alpha_last < 0.96)
	if fighter != null:
		var t_hk: Variant = fighter.get("hit_reaction_kind")
		if t_hk is String:
			tel_hit_kind = String(t_hk)
		var t_hs: Variant = fighter.get("hit_reaction_seq")
		if t_hs is int:
			tel_hit_seq = int(t_hs)
		var t_hst: Variant = fighter.get("hit_state")
		if t_hst is int:
			tel_hit_state = int(t_hst)
		var t_hsub: Variant = fighter.get("hit_state_sub_kind")
		if t_hsub is String:
			tel_hit_sub = String(t_hsub)
		if fighter.has_method("get_bound_compress_ratio"):
			tel_bound_compress = clampf(float(fighter.call("get_bound_compress_ratio")), 0.0, 1.0)
		if tel_hit_sub == "otg_lift" and (tel_hit_kind == "launch" or tel_hit_kind == ""):
			tel_hit_kind = "otg_lift"
		elif (tel_hit_state == 5 or tel_hit_sub == "hard_knockdown") and state == 10:
			tel_hit_kind = "hard_knockdown"
		var t_ap: Variant = fighter.get("attack_phase_name")
		if t_ap is String and String(t_ap) != "" and eff_attack_phase == "":
			eff_attack_phase = String(t_ap)
		var t_pp: Variant = fighter.get("attack_phase_progress")
		if (t_pp is float or t_pp is int) and eff_phase_prog <= 0.0:
			eff_phase_prog = float(t_pp)
		var t_winv: Variant = fighter.get("wakeup_invincible_timer")
		if (t_winv is float or t_winv is int) and float(t_winv) > 0.0:
			tel_wakeup_invul = true
	_bound_compress_ratio = tel_bound_compress
	_hit_state_id = tel_hit_state
	var tel_move_id: String = attack_id
	if fighter != null:
		var t_am: Variant = fighter.get("_active_move")
		if t_am is Dictionary:
			var am_id: String = str((t_am as Dictionary).get("id", ""))
			if am_id != "":
				tel_move_id = "%s:%d" % [am_id, combo_step]
	_active_move_id = tel_move_id if state == 4 else ""

	if state == 4:
		if _hit_reaction_timer > 0.0:
			_hit_reaction_timer = 0.0
			_hit_reaction_kind = ""
			_hit_reaction_restart = false
		_last_synced_fighter_hit_kind = ""
	elif state == 10:
		# Guaranteed supine flat-on-back sprawl (Falling_Back_Death u=0.64..0.92, hipsY <= 0.16m) for BOTH DOWNED_OTG_PICKUP & HARD_KNOCKDOWN!
		var desired_down_kind: String = "hard_knockdown" if (tel_hit_state == 5 or tel_hit_sub == "hard_knockdown") else "downed"
		if (_hit_reaction_kind != "downed" and _hit_reaction_kind != "hard_knockdown") or _prev_state != 10:
			set_hit_reaction(desired_down_kind, Vector3(0.0, 0.0, -1.0), 1.0)
			_downed_elapsed = 0.0
		else:
			_hit_reaction_kind = desired_down_kind
			_downed_elapsed += delta
			_hit_reaction_restart = false
		_hit_reaction_timer = maxf(0.02, _hit_reaction_timer - delta)
		_last_synced_fighter_hit_kind = desired_down_kind
	elif tel_hit_kind != "":
		var seq_advanced: bool = (tel_hit_seq > 0 and tel_hit_seq != _last_synced_fighter_hit_seq)
		if seq_advanced or (tel_hit_kind != _last_synced_fighter_hit_kind and tel_hit_kind != _hit_reaction_kind):
			_last_synced_fighter_hit_kind = tel_hit_kind
			if tel_hit_seq > 0:
				_last_synced_fighter_hit_seq = tel_hit_seq
			set_hit_reaction(tel_hit_kind, _hit_reaction_dir, 1.0)
		elif state == 9:
			# Advance hit-reaction timer smoothly so recoil/spin/kneel animates, then hold posture until stun ends (never snap bolt-upright!)
			if not _hit_reaction_restart:
				var min_hold := 0.02 * _hit_reaction_duration if tel_hit_kind in ["screw_spin", "screw_slide"] else 0.10 * _hit_reaction_duration
				_hit_reaction_timer = maxf(min_hold, _hit_reaction_timer - delta)
			_hit_reaction_restart = false
		elif tel_hit_kind in ["escape_backflip", "escape_tech_stand"]:
			if not _hit_reaction_restart:
				_hit_reaction_timer = maxf(0.0, _hit_reaction_timer - delta)
				if _hit_reaction_timer <= 0.0:
					_hit_reaction_kind = ""
					if body_pivot != null:
						body_pivot.rotation.x = wrapf(body_pivot.rotation.x, -PI, PI)
						body_pivot.rotation.z = wrapf(body_pivot.rotation.z, -PI, PI)
			_hit_reaction_restart = false
	elif _last_synced_fighter_hit_kind != "":
		_last_synced_fighter_hit_kind = ""
		_hit_reaction_timer = 0.0
		_hit_reaction_kind = ""
		_hit_reaction_restart = false
		if body_pivot != null:
			body_pivot.rotation.x = wrapf(body_pivot.rotation.x, -PI, PI)
			body_pivot.rotation.z = wrapf(body_pivot.rotation.z, -PI, PI)
	elif _hit_reaction_timer > 0.0:
		if not _hit_reaction_restart:
			_hit_reaction_timer = maxf(0.0, _hit_reaction_timer - delta)
			if state == 9 and not is_on_floor:
				_hit_reaction_timer = maxf(_hit_reaction_timer, 0.12)
			elif _hit_reaction_timer <= 0.0:
				_hit_reaction_kind = ""
	else:
		if state == 9 and _prev_state != 9:
			set_hit_reaction("light" if is_on_floor else "launch", Vector3(0.0, 0.0, -1.0), 0.90)

	if state != 10:
		_downed_elapsed = 0.0
	# Landing cushion timer: triggered on airborne -> floor touchdown in BOTH stationary & moving jumps; cancelable on attack/dash/guard/jump/fast-run
	if _was_airborne and is_on_floor and state in [0, 1, 3] and _hit_reaction_timer <= 0.0:
		_landing_timer = LANDING_CUSHION_DURATION
	elif not is_on_floor or state in [2, 4, 5, 6, 7, 8, 9, 10, 11, 12, 14] or (state == 1 and move_speed_ratio > 0.72):
		_landing_timer = 0.0
	elif _landing_timer > 0.0:
		_landing_timer = maxf(0.0, _landing_timer - delta)

	if _use_glb_model:
		_update_glb_pose(
			delta,
			state,
			is_on_floor,
			move_speed_ratio,
			eff_attack_phase,
			attack_id,
			attack_progress,
			weapon_archetype,
			eff_phase_prog,
			motion_style,
			combo_step
		)
	else:
		_update_primitive_pose(
			delta, state, is_on_floor, move_speed_ratio, eff_attack_phase, attack_id, attack_progress, weapon_archetype, eff_phase_prog
		)

	_hit_reaction_restart = false
	_prev_attack_phase = eff_attack_phase
	_prev_attack_id = attack_id
	_prev_move_id = _active_move_id
	_prev_state = state
	_was_airborne = not is_on_floor

	_awakening_anim_parts["_move_speed_ratio"] = move_speed_ratio
	_awakening_anim_parts["_is_on_floor"] = is_on_floor
	_awakening_anim_parts["_attack_progress"] = attack_progress
	_awakening_anim_parts["_phase_progress"] = eff_phase_prog
	_awakening_anim_parts["_hit_reaction_timer"] = _hit_reaction_timer
	_awakening_anim_parts["_hit_reaction_kind"] = _hit_reaction_kind
	_update_awakening_animations(delta, state, eff_attack_phase, attack_id)

	_collect_gimmick_telemetry(fighter)
	var face_hit_k: String = _hit_reaction_kind if (_hit_reaction_timer > 0.0 and state != 4) else ""
	_update_face_expression(state, face_hit_k, eff_attack_phase)
	if _hero_gimmick_rig != null:
		var atk_hit_k: String = _hit_reaction_kind if (_hit_reaction_timer > 0.0 and state != 4) else ""
		var suppress_legacy_gimmick: bool = (_body_morph_id != "" or _custom_modular_active)
		var gimmick_acc_id: int = -1 if suppress_legacy_gimmick else _active_acc_id
		var sp_g: String = "" if suppress_legacy_gimmick else _get_lol_stance_profile(_active_acc_id)
		var b_xf: Transform3D = body_pivot.transform if body_pivot != null else Transform3D.IDENTITY
		var sh_r: Vector3 = _get_gimmick_bone_local(_gimmick_bone_arm_r, Vector3(-0.20, 1.38, 0.04)) + Vector3(0.0, -0.04, 0.08)
		var sh_l: Vector3 = _get_gimmick_bone_local(_gimmick_bone_arm_l, Vector3(0.20, 1.38, 0.04)) + Vector3(0.0, -0.04, 0.08)
		var hp_r: Vector3 = _get_gimmick_bone_local(_gimmick_bone_hip_r, Vector3(-0.10, 0.90, 0.04)) + Vector3(0.0, 0.0, 0.06)
		var hd_p: Vector3 = _get_gimmick_bone_local(_gimmick_bone_head, Vector3(0.0, 1.56, 0.04))
		if _awakening_replace_human or _awakening_hide_human:
			var sc_a: float = maxf(_awakening_rig_scale, 1.0)
			sh_r = Vector3(-0.22 * sc_a, 1.36 * sc_a, 0.10)
			sh_l = Vector3(0.22 * sc_a, 1.36 * sc_a, 0.10)
			hp_r = Vector3(-0.11 * sc_a, 0.88 * sc_a, 0.08)
			hd_p = Vector3(0.0, 1.62 * sc_a, 0.08)
		_hero_gimmick_rig.update_gimmicks(
			delta,
			_anim_time,
			b_xf,
			state,
			gimmick_acc_id,
			sp_g,
			eff_attack_phase,
			eff_phase_prog,
			attack_id,
			motion_style,
			atk_hit_k,
			_awakening_form,
			_awakening_rig_scale,
			tel_wakeup_invul,
			sh_r,
			sh_l,
			hp_r,
			hd_p,
			_gimmick_telemetry
		)

func _update_glb_pose(
	delta: float,
	state: int,
	is_on_floor: bool,
	move_speed_ratio: float,
	attack_phase: String,
	attack_id: String,
	attack_progress: float,
	weapon_archetype: String,
	phase_progress: float,
	motion_style: String,
	combo_step: int
) -> void:
	var clip_name: String = ""
	var blend: float = 0.10
	var speed: float = 1.0
	var restart: bool = false
	var is_sword_wep: bool = weapon_archetype in SWORD_ARCHETYPES
	if _choreographer != null:
		_choreographer.stance_profile = _resolve_active_stance_profile()
		_choreographer.body_morph_profile = _body_morph_id
		_choreographer.bound_compress_ratio = _bound_compress_ratio
		_choreographer.hit_state_id = _hit_state_id
	var resolved_style: String = ""
	if state == 4:
		resolved_style = MOTION_CHOREOGRAPHER.resolve_motion_style(motion_style, attack_id, weapon_archetype, combo_step, state)
		resolved_style = MOTION_CHOREOGRAPHER.resolve_body_morph_attack_style(_body_morph_id, attack_id, resolved_style, weapon_archetype)
	elif state == 6 or state == 7 or state == 12:
		resolved_style = "grab_throw"

	var active_hit_kind: String = _hit_reaction_kind if (_hit_reaction_timer > 0.0 and state != 4) else ""
	var hit_prog: float = 0.0
	var was_downed_or_getup: bool = (_prev_state == 10 or _prev_state == 14 or MIXAMO_FLOOR_CLIPS.has(_current_anim))
	if active_hit_kind != "":
		if (active_hit_kind == "downed" or active_hit_kind == "hard_knockdown") and state == 10:
			hit_prog = clampf(_downed_elapsed / 0.72, 0.0, 1.0)
		else:
			hit_prog = clampf(1.0 - (_hit_reaction_timer / maxf(_hit_reaction_duration, 0.01)), 0.0, 1.0)
	elif state == 9:
		active_hit_kind = _last_synced_fighter_hit_kind if _last_synced_fighter_hit_kind != "" else ("light" if is_on_floor else "launch")
		hit_prog = 0.85
	elif state == 14 and _body_morph_id != "" and _fighter_owner != null:
		var wr_t: Variant = _fighter_owner.get("_wakeup_roll_timer")
		if wr_t is float or wr_t is int:
			hit_prog = clampf(1.0 - (float(wr_t) / 0.42), 0.0, 1.0)
		else:
			hit_prog = 0.65
	if active_hit_kind != "":
		var use_mixamo_getup := false
		if (active_hit_kind == "downed" or active_hit_kind == "hard_knockdown") and _body_morph_id != "" and state == 10 and _fighter_owner != null:
			var rem_dn: Variant = _fighter_owner.get("_hitstun_timer")
			var is_otg_rec: bool = bool(_fighter_owner.get("_down_hit_recovery"))
			var f_hit_state: int = int(_fighter_owner.call("get_hit_state")) if _fighter_owner.has_method("get_hit_state") else _hit_state_id
			var f_otg_ratio: float = float(_fighter_owner.call("get_otg_window_ratio")) if _fighter_owner.has_method("get_otg_window_ratio") else 0.0
			var otg_window_open: bool = (f_hit_state == 4 or f_otg_ratio > 0.0)
			# Strict OTG guard: NEVER start Kip_Up while DOWNED_OTG_PICKUP (4) or get_otg_window_ratio() > 0.0;
			# trigger ONLY during HARD_KNOCKDOWN wakeup (rem_dn <= 0.65s), mapped to u=0.24..0.76 (~1.62x <= 1.65x)!
			if not is_otg_rec and not otg_window_open and (rem_dn is float or rem_dn is int) and float(rem_dn) > 0.0 and float(rem_dn) <= 0.65:
				use_mixamo_getup = true
				var wu_raw: float = clampf(1.0 - (float(rem_dn) / 0.65), 0.0, 1.0)
				hit_prog = lerpf(0.032, 0.845, wu_raw)
		if use_mixamo_getup:
			clip_name = _pick_anim(PackedStringArray(["mixamo/Kip_Up", "mixamo_action_adventure/falling_to_roll", "ual2/LayToIdle", "Idle"]))
		elif _choreographer != null:
			clip_name = _pick_anim(_choreographer.pick_base_clip_candidates(state, attack_phase, resolved_style, weapon_archetype, active_hit_kind, is_on_floor))
		else:
			clip_name = _pick_anim(ANIM_STUN, "stun")
		var is_bounce_compress: bool = (active_hit_kind == "ground_bounce" and _bound_compress_ratio > 0.0)
		blend = 0.025 if is_bounce_compress else 0.10
		speed = 1.05
		restart = _hit_reaction_restart
	else:
		match state:
			0: # IDLE (also handles stationary jump takeoff jumping_up & stationary soft_landing cushion!)
				if _body_morph_id != "":
					if not is_on_floor:
						if not _was_airborne:
							clip_name = _pick_anim(PackedStringArray(["mixamo_action_adventure/jumping_up", "mixamo_action_adventure/falling_idle", "Jump_Start"]))
							blend = 0.08
							speed = 1.0
							restart = true
						elif _current_anim == "mixamo_action_adventure/jumping_up" and _choreographer != null and _choreographer._mixamo_clip_elapsed < 0.25:
							clip_name = _current_anim
							blend = 0.08
							speed = 1.0
						else:
							clip_name = _pick_anim(PackedStringArray(["mixamo_action_adventure/falling_idle", "ual2/NinjaJump_Idle", "Jump"]))
							blend = 0.14
							speed = 0.95
					elif _landing_timer > 0.0:
						clip_name = _pick_anim(PackedStringArray(["mixamo_overhaul/soft_landing", "mixamo_action_adventure/hard_landing", "Jump_Land", "Idle"]))
						blend = 0.08
						speed = 1.0
						restart = (_current_anim != clip_name)
					elif _body_morph_id == BODY_MORPH.BODY_AGILE:
						clip_name = _pick_anim(PackedStringArray(["mixamo/Bouncing_Fight_Idle", "mixamo/Fighting_Idle", "Idle"]))
						blend = 0.16
						speed = 0.88
					else:
						clip_name = _pick_anim(PackedStringArray(["mixamo/Fighting_Idle", "mixamo_action_adventure/idle_2", "Idle"]))
						blend = 0.16
						speed = 0.94
				elif not is_on_floor:
					if not _was_airborne:
						clip_name = _pick_anim(ANIM_JUMP_START, "jump_start")
						blend = 0.08
						speed = 1.05
						restart = true
					elif (_current_anim == "Jump_Start" or _current_anim == "ual2/NinjaJump_Start") and _anim_player != null and _anim_player.is_playing():
						clip_name = _current_anim
						blend = 0.08
						speed = 1.05
					else:
						clip_name = _pick_anim(ANIM_IDLE_AIR, "idle_air")
						blend = 0.14
						speed = 1.0
				elif is_sword_wep:
					clip_name = _pick_anim(ANIM_IDLE_SWORD, "idle_sword")
					blend = 0.16
					speed = 1.0
				else:
					clip_name = _pick_anim(ANIM_IDLE_DEFAULT, "idle")
					blend = 0.16
					speed = 1.0
			1: # MOVE (3-body run clips + walk acceleration + moving jump & soft_landing cushion!)
				if _body_morph_id != "":
					if not is_on_floor:
						if not _was_airborne:
							clip_name = _pick_anim(PackedStringArray(["mixamo_action_adventure/jumping_up", "mixamo_action_adventure/falling_idle", "Jump_Start"]))
							blend = 0.08
							speed = 1.0
							restart = true
						elif _current_anim == "mixamo_action_adventure/jumping_up" and _choreographer != null and _choreographer._mixamo_clip_elapsed < 0.25:
							clip_name = _current_anim
							blend = 0.08
							speed = 1.0
						else:
							clip_name = _pick_anim(PackedStringArray(["mixamo_action_adventure/falling_idle", "ual2/NinjaJump_Idle", "Jump"]))
							blend = 0.14
							speed = 0.95
					elif _landing_timer > 0.0:
						clip_name = _pick_anim(PackedStringArray(["mixamo_overhaul/soft_landing", "mixamo_action_adventure/hard_landing", "Jump_Land", "Idle"]))
						blend = 0.08
						speed = 1.0
						restart = (_current_anim != clip_name)
					elif motion_style == "walk" or (move_speed_ratio > 0.02 and move_speed_ratio < 0.62):
						clip_name = _pick_anim(PackedStringArray(["mixamo_action_adventure/walking", "mixamo_action_adventure/running", "Walk"]))
						blend = 0.14
						speed = clampf((move_speed_ratio * 4.65) / 1.50, 0.75, 1.45)
					elif _body_morph_id == BODY_MORPH.BODY_AGILE:
						clip_name = _pick_anim(PackedStringArray(["mixamo_overhaul/fast_run", "mixamo_action_adventure/running", "Jog_Fwd"]))
						blend = 0.14
						speed = clampf((move_speed_ratio * 4.65) / 4.25, 0.75, 1.55)
					elif _body_morph_id == BODY_MORPH.BODY_HEAVY:
						clip_name = _pick_anim(PackedStringArray(["mixamo_overhaul/heavy_jog", "mixamo_action_adventure/running", "Jog_Fwd"]))
						blend = 0.14
						speed = clampf((move_speed_ratio * 4.65) / 2.25, 0.75, 1.76)
					else:
						clip_name = _pick_anim(PackedStringArray(["mixamo_action_adventure/running", "mixamo_action_adventure/walking", "Jog_Fwd"]))
						blend = 0.14
						speed = clampf((move_speed_ratio * 4.65) / 3.35, 0.75, 1.65)
				elif not is_on_floor:
					if not _was_airborne:
						clip_name = _pick_anim(ANIM_JUMP_START, "jump_start")
						blend = 0.10
						speed = 1.08
						restart = true
					elif (_current_anim == "Jump_Start" or _current_anim == "ual2/NinjaJump_Start") and _anim_player != null and _anim_player.is_playing():
						clip_name = _current_anim
						blend = 0.10
						speed = 1.08
					else:
						clip_name = _pick_anim(ANIM_IDLE_AIR, "idle_air")
						blend = 0.14
						speed = 1.0
				else:
					clip_name = _pick_anim(ANIM_MOVE_GND, "move_gnd")
					blend = 0.14
					speed = clampf(move_speed_ratio * 1.02, 0.88, 1.16)
			2, 5: # DASH / CHASE_DASH (3-body separated run/dash + sleek forward aerial chase-rush!)
				if _body_morph_id != "":
					if not is_on_floor:
						if state == 5:
							clip_name = _pick_anim(PackedStringArray(["mixamo/Flying_Kick", "mixamo_action_adventure/jumping_up", "mixamo_action_adventure/falling_idle", "Jump"]))
							blend = 0.06
							speed = 1.0
							restart = (_prev_state != 5)
						else:
							clip_name = _pick_anim(PackedStringArray(["mixamo_action_adventure/falling_idle", "ual2/NinjaJump_Idle", "Jump"]))
							blend = 0.12
							speed = 1.02
					else:
						var is_backdash := (motion_style in ["dodge_backward", "backdash", "dodging_back"])
						if not is_backdash and _fighter_owner != null:
							var f_vel: Variant = _fighter_owner.get("velocity")
							var f_dir: Variant = _fighter_owner.get("facing_dir")
							if f_vel is Vector3 and f_dir is Vector3:
								var fv := Vector3((f_vel as Vector3).x, 0.0, (f_vel as Vector3).z)
								var fd := Vector3((f_dir as Vector3).x, 0.0, (f_dir as Vector3).z)
								if fv.length_squared() > 0.25 and fd.length_squared() > 0.01 and fv.normalized().dot(fd.normalized()) < -0.25:
									is_backdash = true
						if is_backdash:
							clip_name = _pick_anim(PackedStringArray(["mixamo/Dodging_Back", "mixamo_action_adventure/falling_to_roll", "Roll"]))
							restart = (_prev_state != state)
						elif _body_morph_id == BODY_MORPH.BODY_AGILE:
							clip_name = _pick_anim(PackedStringArray(["mixamo_overhaul/fast_run", "mixamo_action_adventure/running", "Sprint"]))
						elif _body_morph_id == BODY_MORPH.BODY_HEAVY:
							clip_name = _pick_anim(PackedStringArray(["mixamo_action_adventure/running", "mixamo_overhaul/heavy_jog", "Sprint"]))
						else:
							clip_name = _pick_anim(PackedStringArray(["mixamo_overhaul/fast_run", "mixamo_action_adventure/running", "Sprint", "Jog_Fwd"]))
						blend = 0.11
						speed = clampf((move_speed_ratio * 4.65) / (3.35 if _body_morph_id == BODY_MORPH.BODY_HEAVY else 4.25), 0.85, 1.65)
				elif not is_on_floor:
					clip_name = _pick_anim(ANIM_DASH_AIR, "dash_air")
					blend = 0.12
					speed = 1.05
				else:
					clip_name = _pick_anim(ANIM_DASH_GND, "dash_gnd")
					blend = 0.12
					speed = 1.15
			3: # BRAKE
				if _body_morph_id != "":
					clip_name = _pick_anim(PackedStringArray(["mixamo_action_adventure/run_to_stop", "mixamo_action_adventure/hard_landing", "Jump_Land", "Idle"]))
				else:
					clip_name = _pick_anim(ANIM_BRAKE, "brake")
				blend = 0.12
				speed = 1.08
				restart = (_prev_state != 3)
			8: # GUARD
				if _body_morph_id != "":
					clip_name = _pick_anim(PackedStringArray(["mixamo/Center_Block", "ual2/Sword_Block", "Crouch_Idle", "Idle"]))
				else:
					clip_name = _pick_anim(ANIM_GUARD, "guard")
				blend = 0.12
				speed = 0.96
			9: # STUNNED
				if _body_morph_id != "" and _choreographer != null:
					clip_name = _pick_anim(_choreographer.pick_base_clip_candidates(9, "", "", weapon_archetype, "light" if is_on_floor else "air_hit", is_on_floor))
				else:
					clip_name = _pick_anim(ANIM_STUN, "stun")
				blend = 0.10
				speed = 1.04
				restart = (_prev_state != 9)
			10: # DOWNED (100% unified supine Falling_Back_Death sprawl!)
				if _body_morph_id != "":
					if _choreographer != null:
						clip_name = _pick_anim(_choreographer.pick_base_clip_candidates(10, "", "", weapon_archetype, "downed", is_on_floor))
					else:
						clip_name = _pick_anim(PackedStringArray(["mixamo/Falling_Back_Death", "Death01"]))
				else:
					clip_name = _pick_anim(ANIM_DOWN, "down")
				blend = 0.12
				speed = 1.12
				restart = (_prev_state != 10)
			11: # CHARGING
				clip_name = _pick_anim(ANIM_IDLE_DEFAULT, "idle") if _body_morph_id != "" else _pick_anim(ANIM_CHARGE, "charge")
				blend = 0.12
				speed = 1.02
				restart = (_prev_state != 11)
			12: # GRAB_HOLD
				clip_name = _pick_anim(ANIM_GRAB, "grab")
				blend = 0.12
				speed = 1.10
				restart = (_prev_state != 12)
			6, 7: # THROW_WINDUP / THROW_RECOVERY
				if _body_morph_id == BODY_MORPH.BODY_HEAVY:
					clip_name = _pick_anim(PackedStringArray(["mixamo_overhaul/heavy_slam", "mixamo_overhaul/mutant_punch", "ual2/OverhandThrow", "Punch_Cross"]))
				else:
					clip_name = _pick_anim(ANIM_THROW, "throw")
				blend = 0.10
				speed = 1.18
				restart = (_prev_state != state)
			14: # WAKEUP_ROLL (NEVER Roll_RM or 8.33s Getting_Up!)
				if _body_morph_id == BODY_MORPH.BODY_AGILE:
					clip_name = _pick_anim(PackedStringArray(["mixamo/Kip_Up", "mixamo_action_adventure/falling_to_roll", "Roll"]))
				elif _body_morph_id != "":
					clip_name = _pick_anim(PackedStringArray(["mixamo_action_adventure/falling_to_roll", "mixamo/Kip_Up", "ual2/LayToIdle", "Roll"]))
				else:
					clip_name = _pick_anim(ANIM_ROLL, "roll")
				blend = 0.10
				speed = 1.16
				restart = (_prev_state != 14)
			15: # AIMING
				if _body_morph_id != "":
					clip_name = _pick_anim(PackedStringArray(["mixamo/Fighting_Idle", "Spell_Simple_Idle", "Idle"]))
				else:
					clip_name = _pick_anim(ANIM_AIM, "aim")
				blend = 0.14
				speed = 0.96
			4: # ATTACK (NEVER Sword_Attack_RM!)
				if _choreographer != null:
					clip_name = _pick_anim(_choreographer.pick_base_clip_candidates(state, attack_phase, resolved_style, weapon_archetype, ""))
				elif is_sword_wep:
					clip_name = _pick_anim(ANIM_ATK_SWORD, "atk_sword")
				else:
					clip_name = _pick_anim(ANIM_ATK_CROSS, "atk_cross")
				blend = 0.10
				speed = 1.08 if (resolved_style == "jab_left" or resolved_style == "cross_right") else 1.00
				restart = (_prev_state != 4 or _prev_attack_id != attack_id or _prev_move_id != _active_move_id or (_prev_attack_phase != "" and _prev_attack_phase != "windup" and attack_phase == "windup"))
			_:
				clip_name = _pick_anim(ANIM_IDLE_DEFAULT, "idle")
				blend = 0.16
				speed = 1.0

	if clip_name.begins_with("ual2/"):
		match clip_name:
			"ual2/Sword_Heavy_Combo":
				speed = 1.12
			"ual2/Sword_Regular_C":
				speed = 1.10
			"ual2/Sword_Dash":
				speed = 1.18
			"ual2/OverhandThrow":
				speed = 1.16
			"ual2/LayToIdle":
				speed = 1.18
			"ual2/NinjaJump_Land":
				speed = 1.14
			"ual2/NinjaJump_Start":
				speed = 1.15
			"ual2/Sword_Regular_A", "ual2/Sword_Regular_B":
				speed = 1.10
			"ual2/Melee_Hook":
				speed = 1.12
			"ual2/Hit_Knockback":
				speed = 1.08
			"ual2/Sword_Block":
				speed = 1.02

	var next_is_mixamo: bool = is_mixamo_clip(clip_name)
	if was_downed_or_getup and state != 10 and state != 14 and active_hit_kind == "":
		blend = 0.14
		restart = true
	elif next_is_mixamo:
		blend = 0.025 if (active_hit_kind == "ground_bounce" and _bound_compress_ratio > 0.0) else 0.08
		speed = 0.001

	_play_glb_clip(clip_name, blend, speed, restart)
	if _anim_player != null:
		_anim_player.advance(maxf(delta, 0.0))
		if _modular_v3_active and _modular_assembler != null and not _anim_player.is_inside_tree() and _current_anim != "" and _anim_player.has_animation(_current_anim):
			_modular_assembler.apply_animation_tracks_direct(_anim_player.get_animation(_current_anim), _anim_player.current_animation_position)
	_was_mixamo_clip_active = is_mixamo_clip(_current_anim)

	var target_body_pos := Vector3.ZERO
	var target_body_rot := Vector3.ZERO
	var target_body_scale := Vector3.ONE
	var body_blend: float = clampf(delta * 18.0, 0.0, 1.0)

	if _choreographer != null:
		_choreographer.stance_profile = _resolve_active_stance_profile()
		_choreographer.body_morph_profile = _body_morph_id
		_choreographer.bound_compress_ratio = _bound_compress_ratio
		_choreographer.hit_state_id = _hit_state_id
		_choreographer.active_move_id = _active_move_id
		_choreographer.direct_track_assembler = _modular_assembler if _modular_v3_active else null
		_choreographer._inert_hl_override = 0.024 if (active_hit_kind == "ground_bounce" and _bound_compress_ratio > 0.0) else 0.0
		_choreographer.hit_duration = 0.65 if (_current_anim == "mixamo/Kip_Up" and state == 10) else (0.72 if ((active_hit_kind == "downed" or active_hit_kind == "hard_knockdown") and state == 10) else maxf(_hit_reaction_duration, 0.20))
		_choreographer.limb_weight_mult = 0.44 if (state == 4 and _current_anim.begins_with("ual2/")) else 1.0
		_choreographer.evaluate(
			delta,
			_anim_time,
			state,
			is_on_floor,
			move_speed_ratio,
			attack_phase,
			attack_id,
			attack_progress,
			weapon_archetype,
			phase_progress,
			resolved_style,
			active_hit_kind,
			hit_prog,
			_hit_reaction_dir,
			_hit_reaction_intensity
		)
		target_body_pos = _choreographer.out_body_pos
		target_body_rot = _choreographer.out_body_rot
		target_body_scale = _choreographer.out_body_scale
		if _choreographer.out_wrap_yaw_on_entry:
			body_pivot.rotation.y = wrapf(body_pivot.rotation.y, -PI, PI)
		var eff_b_spd: float = clampf(_choreographer.out_blend_speed, 8.0, 26.0)
		body_blend = 1.0 if (_choreographer.out_instant_snap and active_hit_kind in ["escape_backflip", "screw_spin", "screw_slide"]) else (1.0 - exp(-eff_b_spd * maxf(delta, 0.0)))

	# Preserve colossal replacement awakening behavior cleanly (Susanoo / Full Dragon), lowering hover cleanly on DOWNED/STUNNED!
	var allow_hover: bool = (_awakening_hover_y > 0.001 and state != 10 and state != 9)
	if _awakening_form == "susanoo" or _awakening_replace_human or _awakening_hide_human:
		target_body_pos = Vector3(0.0, _awakening_hover_y if allow_hover else 0.0, 0.0)
		target_body_rot = Vector3.ZERO
		target_body_scale = Vector3.ONE
		if allow_hover:
			target_body_pos.y = maxf(0.0, _awakening_hover_y + sin(_anim_time * 3.4) * 0.05)
	elif allow_hover:
		target_body_pos.y += maxf(0.0, _awakening_hover_y + sin(_anim_time * 3.4) * 0.05)

	# Wave 27: undo last frame's transient contact-fit / kneel-contact offsets before blending (no accumulation drift).
	if absf(_applied_fit_z) > 0.0:
		body_pivot.position.z -= _applied_fit_z
		_applied_fit_z = 0.0
	if absf(_applied_kneel_dy) > 0.0:
		body_pivot.position.y -= _applied_kneel_dy
		_applied_kneel_dy = 0.0
	body_pivot.position = body_pivot.position.lerp(target_body_pos, body_blend)
	body_pivot.rotation = Vector3(
		lerp_angle(body_pivot.rotation.x, target_body_rot.x, body_blend),
		lerp_angle(body_pivot.rotation.y, target_body_rot.y, body_blend),
		lerp_angle(body_pivot.rotation.z, target_body_rot.z, body_blend)
	)
	body_pivot.scale = body_pivot.scale.lerp(target_body_scale, body_blend)
	if state == 14 and _skeleton != null:
		# Ukemi roll: the blend out of the lying pose sank head/shoulders up to 0.45m into the floor; lift by the deficit.
		# ponytail: scans every DEF- bone (~150) only during the 0.42s roll; cache indices if this ever spreads to other states
		var floor_y: float = global_position.y + body_pivot.position.y
		var low_y: float = INF
		for bi in _skeleton.get_bone_count():
			var bn: String = _skeleton.get_bone_name(bi)
			if bn.begins_with("DEF-") and not (bn.contains("f_") or bn.contains("toe") or bn.contains("thumb") or bn.contains("palm")):
				low_y = minf(low_y, (_skeleton.global_transform * _skeleton.get_bone_global_pose(bi).origin).y - floor_y)
		if low_y < 0.06:
			body_pivot.position.y = maxf(body_pivot.position.y, 0.06 - low_y)
	# Universal ALL-HERO Attack HIPS Yaw Stabilizer (restored pre-dd1a3d0 MOT-05 baseline):
	# Guarantees NO attack clip or procedural strike ever leaves the character twisted sideways/backward!
	if state == 4 and _skeleton != null and not is_mixamo_clip(_current_anim) and resolved_style != "spin_slash_360" and resolved_style != "aqua_rising_launch" and not _awakening_replace_human and not _awakening_hide_human:
		var sh_l_i: int = _gimmick_bone_arm_l
		var sh_r_i: int = _gimmick_bone_arm_r
		if sh_l_i >= 0 and sh_r_i >= 0:
			var p_l: Vector3 = body_pivot.transform * _skeleton.get_bone_global_pose(sh_l_i).origin
			var p_r: Vector3 = body_pivot.transform * _skeleton.get_bone_global_pose(sh_r_i).origin
			var sh_vec: Vector3 = p_l - p_r
			sh_vec.y = 0.0
			if sh_vec.length_squared() > 0.002:
				var chest_fwd: Vector3 = sh_vec.cross(Vector3.UP).normalized()
				var net_yaw: float = atan2(chest_fwd.x, chest_fwd.z)
				var max_net_yaw: float = 0.45
				if absf(net_yaw) > max_net_yaw:
					var fix_yaw: float = net_yaw - clampf(net_yaw, -max_net_yaw, max_net_yaw)
					body_pivot.rotation.y = wrapf(body_pivot.rotation.y - fix_yaw, -PI, PI)
	if _custom_modular_active or _body_morph_id != "":
		_apply_custom_proportions_to_skeleton()
	# Wave 27: contact-fit lunge (strike limb meets victim surface, torso non-penetrating) + ground-contact leg solver.
	var ik_mode_l: int = LEG_IK_NONE
	var ik_mode_r: int = LEG_IK_NONE
	var human_ok: bool = _skeleton != null and not _awakening_replace_human and not _awakening_hide_human
	if _choreographer != null and human_ok:
		_apply_contact_fit(_choreographer.out_contact_fit, _choreographer.out_contact_fit_max, attack_phase, phase_progress)
		if is_on_floor and not allow_hover and state != 10 and _hit_reaction_kind != "downed" and _hit_reaction_kind != "screw_slide":
			ik_mode_l = _choreographer.out_leg_ik_l
			ik_mode_r = _choreographer.out_leg_ik_r
	if human_ok:
		var is_mixamo_floor_clip: bool = MIXAMO_FLOOR_CLIPS.has(_current_anim)
		if (state == 10 or _hit_reaction_kind == "downed" or _hit_reaction_kind == "hard_knockdown" or _hit_reaction_kind == "screw_slide") and not is_mixamo_floor_clip:
			body_pivot.position.y = maxf(body_pivot.position.y, 0.16)
		elif is_on_floor and not allow_hover and not is_mixamo_floor_clip:
			if ik_mode_l != LEG_IK_NONE or ik_mode_r != LEG_IK_NONE:
				_apply_ground_contact_legs(ik_mode_l, ik_mode_r, _choreographer.out_leg_ik_h_l, _choreographer.out_leg_ik_h_r, _choreographer.out_leg_ik_w)
			# Universal Zero-GC Real-Time Foot-Bone Floor Grounding Safety Clamp:
			if not _floor_foot_bone_ids.is_empty():
				var floor_y_w: float = global_position.y
				var sk_xf_c: Transform3D = _skeleton.global_transform
				var min_foot_y: float = 999.0
				for fbi in _floor_foot_bone_ids:
					var fp_y: float = (sk_xf_c * _skeleton.get_bone_global_pose(fbi).origin).y - floor_y_w
					if fp_y < min_foot_y:
						min_foot_y = fp_y
				if min_foot_y < 0.040:
					var lift_dy: float = clampf(0.040 - min_foot_y, 0.0, 0.55)
					body_pivot.position.y += lift_dy
					if ik_mode_l == LEG_IK_KNEEL or ik_mode_r == LEG_IK_KNEEL:
						_applied_kneel_dy += lift_dy
				elif state == 4 and attack_phase == "recovery" and (attack_id == "d_c" or attack_id == "d_x" or attack_id == "dash_c" or attack_id == "dash_x") and min_foot_y > 0.14:
					# Grounded DC/DX hard-brake foot lock: eliminates any airborne floating residue during Recovery!
					var drop_w: float = clampf(phase_progress * 1.4, 0.25, 1.0)
					var drop_dy: float = clampf((min_foot_y - 0.08) * drop_w, 0.0, 0.45)
					body_pivot.position.y -= drop_dy
					_applied_kneel_dy -= drop_dy
	_sync_bone_attachments()

func _update_primitive_pose(
	delta: float,
	state: int,
	is_on_floor: bool,
	move_speed_ratio: float,
	attack_phase: String,
	attack_id: String,
	attack_progress: float,
	weapon_archetype: String,
	phase_progress: float
) -> void:
	var target_body_pos := Vector3.ZERO
	var target_body_rot := Vector3.ZERO
	var target_body_scale := Vector3.ONE
	var target_torso_rot := Vector3.ZERO
	var target_head_rot := Vector3.ZERO
	var l_arm := Vector3(-0.35, 0.0, 0.14)
	var r_arm := Vector3(-0.35, 0.0, -0.14)
	var l_elbow := Vector3(-1.35, 0.0, 0.0)
	var r_elbow := Vector3(-1.35, 0.0, 0.0)
	var l_leg := Vector3.ZERO
	var r_leg := Vector3.ZERO
	var l_knee := Vector3(0.28, 0.0, 0.0)
	var r_knee := Vector3(0.28, 0.0, 0.0)
	var l_hand_rot := Vector3.ZERO
	var r_hand_rot := Vector3.ZERO
	var l_arm_scale := Vector3.ONE
	var r_arm_scale := Vector3.ONE
	var blend_spd := 24.0
	var instant_snap := false

	match state:
		0: # IDLE
			var bob := sin(_anim_time * 5.6)
			target_body_pos.y = -0.05 + bob * 0.025
			l_leg = Vector3(-0.24, 0.0, 0.12)
			r_leg = Vector3(0.22, 0.0, -0.12)
			l_knee = Vector3(0.34, 0.0, 0.0)
			r_knee = Vector3(0.34, 0.0, 0.0)
			if weapon_archetype == "sword":
				target_torso_rot.y = 0.34
				r_arm = Vector3(-0.65, -0.18, -0.18)
				r_elbow = Vector3(-0.95, 0.0, 0.0)
				r_hand_rot = Vector3(1.18, 0.0, 0.0)
				l_arm = Vector3(-0.55, 0.45, 0.22)
				l_elbow = Vector3(-1.35, 0.0, 0.0)
			elif weapon_archetype == "dual_sword":
				target_torso_rot.y = 0.18
				l_arm = Vector3(-0.45, 0.25, 0.34)
				r_arm = Vector3(-0.55, -0.25, -0.34)
				l_elbow = Vector3(-0.85, 0.0, 0.0)
				r_elbow = Vector3(-0.85, 0.0, 0.0)
				l_hand_rot = Vector3(1.05, 0.0, 0.0)
				r_hand_rot = Vector3(1.05, 0.0, 0.0)
			elif weapon_archetype == "heavy":
				target_torso_rot.y = 0.24
				r_arm = Vector3(-0.45, -0.25, -0.35)
				r_elbow = Vector3(-0.95, 0.0, 0.0)
				r_hand_rot = Vector3(1.05, 0.0, 0.0)
				l_arm = Vector3(-0.85, 0.45, 0.25)
				l_elbow = Vector3(-1.45, 0.0, 0.0)
			else:
				target_torso_rot.y = 0.34 + sin(_anim_time * 2.8) * 0.05
				l_arm = Vector3(-0.66 + bob * 0.04, 0.08, 0.24)
				l_elbow = Vector3(-1.22, 0.0, 0.0)
				r_arm = Vector3(-0.56 - bob * 0.04, -0.08, -0.24)
				r_elbow = Vector3(-1.42, 0.0, 0.0)
		1: # MOVE
			if not is_on_floor:
				target_body_rot.x = 0.14
				l_arm = Vector3(-1.05, 0.0, 0.42)
				r_arm = Vector3(-1.05, 0.0, -0.42)
				l_elbow = Vector3(-1.25, 0.0, 0.0)
				r_elbow = Vector3(-1.25, 0.0, 0.0)
				l_leg = Vector3(-0.68, 0.0, 0.08)
				r_leg = Vector3(0.25, 0.0, -0.08)
				l_knee = Vector3(1.25, 0.0, 0.0)
				r_knee = Vector3(0.65, 0.0, 0.0)
			else:
				var s := sin(_anim_time * 13.5) * clampf(move_speed_ratio, 0.45, 1.25)
				target_body_pos.y = -0.05 + absf(s) * 0.06
				target_body_rot.x = 0.22
				target_torso_rot.y = -s * 0.18
				l_elbow = Vector3(-1.45, 0.0, 0.0)
				r_elbow = Vector3(-1.45, 0.0, 0.0)
				l_arm = Vector3(-0.25 - s * 0.58, 0.0, 0.12)
				r_arm = Vector3(-0.25 + s * 0.58, 0.0, -0.12)
				if weapon_archetype in ["sword", "heavy"]:
					r_arm = Vector3(0.35, -0.15, -0.25)
					r_elbow = Vector3(-0.55, 0.0, 0.0)
					r_hand_rot = Vector3(-1.55, 0.0, 0.0)
				elif weapon_archetype == "dual_sword":
					l_arm = Vector3(0.25, 0.15, 0.28)
					r_arm = Vector3(0.25, -0.15, -0.28)
					l_elbow = Vector3(-0.55, 0.0, 0.0)
					r_elbow = Vector3(-0.55, 0.0, 0.0)
					l_hand_rot = Vector3(-1.55, 0.0, 0.0)
					r_hand_rot = Vector3(-1.55, 0.0, 0.0)
				l_leg = Vector3(s * 0.90, 0.0, 0.0)
				r_leg = Vector3(-s * 0.90, 0.0, 0.0)
				l_knee = Vector3(clampf(0.35 + maxf(0.0, s) * 1.15, 0.20, 1.45), 0.0, 0.0)
				r_knee = Vector3(clampf(0.35 + maxf(0.0, -s) * 1.15, 0.20, 1.45), 0.0, 0.0)
		2, 5: # DASH or CHASE_DASH
			var ds := sin(_anim_time * 24.0)
			target_body_pos.y = 0.03 + absf(ds) * 0.07
			target_body_rot.x = 0.52
			target_head_rot.x = -0.40
			l_arm = Vector3(1.10, 0.0, 0.24)
			r_arm = Vector3(1.10, 0.0, -0.24)
			l_elbow = Vector3(-0.35, 0.0, 0.0)
			r_elbow = Vector3(-0.35, 0.0, 0.0)
			r_hand_rot = Vector3(-1.45, 0.0, 0.0)
			l_hand_rot = Vector3(-1.45, 0.0, 0.0)
			l_leg = Vector3(ds * 1.05, 0.0, 0.0)
			r_leg = Vector3(-ds * 1.05, 0.0, 0.0)
			l_knee = Vector3(clampf(0.35 + maxf(0.0, ds) * 1.15, 0.25, 1.45), 0.0, 0.0)
			r_knee = Vector3(clampf(0.35 + maxf(0.0, -ds) * 1.15, 0.25, 1.45), 0.0, 0.0)
		3: # BRAKE
			target_body_pos.y = -0.10
			target_body_rot.x = -0.32
			l_arm = Vector3(-0.9, 0.0, 0.45)
			r_arm = Vector3(-0.9, 0.0, -0.45)
			l_elbow = Vector3(-1.3, 0.0, 0.0)
			r_elbow = Vector3(-1.3, 0.0, 0.0)
			l_leg = Vector3(-0.65, 0.0, 0.0)
			r_leg = Vector3(0.45, 0.0, 0.0)
			l_knee = Vector3(0.65, 0.0, 0.0)
			r_knee = Vector3(0.45, 0.0, 0.0)
		8: # GUARD
			target_body_pos.y = -0.12
			target_body_rot.x = -0.08
			l_arm = Vector3(-1.10, 0.65, 0.18)
			r_arm = Vector3(-1.10, -0.65, -0.18)
			l_elbow = Vector3(-1.55, 0.0, 0.0)
			r_elbow = Vector3(-1.55, 0.0, 0.0)
			l_leg = Vector3(-0.28, 0.0, 0.12)
			r_leg = Vector3(0.28, 0.0, -0.12)
			l_knee = Vector3(0.55, 0.0, 0.0)
			r_knee = Vector3(0.55, 0.0, 0.0)
		9: # STUNNED
			var shake := sin(_anim_time * 36.0) * 0.14
			target_body_rot = Vector3(-0.46, 0.0, shake)
			target_head_rot.x = -0.35
			l_arm = Vector3(-0.4, 0.0, 0.72)
			r_arm = Vector3(-0.4, 0.0, -0.72)
			l_elbow = Vector3(-0.75, 0.0, 0.0)
			r_elbow = Vector3(-0.75, 0.0, 0.0)
			l_leg = Vector3(-0.35, 0.0, 0.15)
			r_leg = Vector3(0.25, 0.0, -0.15)
			l_knee = Vector3(0.45, 0.0, 0.0)
			r_knee = Vector3(0.35, 0.0, 0.0)
		10: # DOWNED
			target_body_pos = Vector3(0.0, -0.48, 0.0)
			target_body_rot = Vector3(-1.48, 0.0, 0.0)
			l_arm = Vector3(-0.2, 0.0, 0.65)
			r_arm = Vector3(-0.2, 0.0, -0.65)
			l_elbow = Vector3(-0.3, 0.0, 0.0)
			r_elbow = Vector3(-0.3, 0.0, 0.0)
			l_knee = Vector3(0.15, 0.0, 0.0)
			r_knee = Vector3(0.15, 0.0, 0.0)
		11: # CHARGING
			var vib := sin(_anim_time * 42.0) * 0.05
			target_body_pos = Vector3(vib, -0.18, 0.0)
			target_body_rot.x = 0.25
			target_body_scale = Vector3(1.10, 0.88, 1.10)
			target_torso_rot.y = -0.75
			r_arm = Vector3(0.25, -0.25, -0.25)
			r_elbow = Vector3(-1.60, 0.0, 0.0)
			l_arm = Vector3(-0.95, 0.45, 0.25)
			l_elbow = Vector3(-1.45, 0.0, 0.0)
			l_knee = Vector3(0.85, 0.0, 0.0)
			r_knee = Vector3(0.85, 0.0, 0.0)
		12: # GRAB_HOLD
			target_body_pos.y = -0.05
			l_arm = Vector3(-2.55, 0.0, 0.22)
			r_arm = Vector3(-2.55, 0.0, -0.22)
			l_elbow = Vector3(-0.45, 0.0, 0.0)
			r_elbow = Vector3(-0.45, 0.0, 0.0)
		6: # THROW_WINDUP
			target_torso_rot.y = -0.8
			r_arm = Vector3(-2.2, -0.2, -0.3)
			l_arm = Vector3(-0.9, 0.4, 0.2)
			r_elbow = Vector3(-0.9, 0.0, 0.0)
			l_elbow = Vector3(-1.4, 0.0, 0.0)
		7: # THROW_RECOVERY
			target_torso_rot.y = 0.72
			target_body_rot.x = 0.26
			r_arm = Vector3(-1.1, 0.4, -0.1)
			r_elbow = Vector3(-0.2, 0.0, 0.0)
		14: # WAKEUP_ROLL
			target_body_pos.y = -0.24
			target_body_rot.x = 1.25
			target_body_scale = Vector3(1.08, 0.82, 1.08)
			l_arm = Vector3(-1.15, 0.3, 0.3)
			r_arm = Vector3(-1.15, -0.3, -0.3)
			l_elbow = Vector3(-1.55, 0.0, 0.0)
			r_elbow = Vector3(-1.55, 0.0, 0.0)
			l_leg = Vector3(-0.9, 0.0, 0.0)
			r_leg = Vector3(-0.9, 0.0, 0.0)
			l_knee = Vector3(1.45, 0.0, 0.0)
			r_knee = Vector3(1.45, 0.0, 0.0)
		15: # AIMING
			var breathe := sin(_anim_time * 9.0) * 0.025
			target_body_pos.y = -0.11 + breathe
			target_body_rot.x = 0.14
			target_torso_rot.y = 0.38
			target_head_rot.y = -0.32
			r_arm = Vector3(-1.35, 0.08, -0.05)
			r_elbow = Vector3(-0.35, 0.0, 0.0)
			r_hand_rot = Vector3(-0.30, 0.0, 0.0)
			l_arm = Vector3(-0.95, 0.55, 0.20)
			l_elbow = Vector3(-1.55, 0.0, 0.0)
			l_leg = Vector3(-0.32, 0.0, 0.14)
			r_leg = Vector3(0.32, 0.0, -0.14)
			l_knee = Vector3(0.52, 0.0, 0.0)
			r_knee = Vector3(0.52, 0.0, 0.0)
		4: # ATTACK
			blend_spd = 42.0
			var is_c2 := (attack_id == "c2" or attack_id.ends_with("2"))
			var is_flurry := (attack_id == "c3")
			var is_c3 := (attack_id in ATTACK_C3_IDS)
			var is_upper := (attack_id in ATTACK_UPPER_IDS)
			var is_heavy_sweep := (attack_id in ATTACK_HEAVY_SWEEP_IDS)
			var is_heavy_slam := (attack_id in ATTACK_HEAVY_SLAM_IDS)
			var is_kick := (weapon_archetype == "fist" and (attack_id in ATTACK_KICK_IDS)) or attack_id in ATTACK_KICK_SPECIAL_IDS
			var is_thrust := attack_id in ATTACK_THRUST_IDS
			var is_sword_move := (weapon_archetype in SWORD_ARCHETYPES) and not is_kick and not is_thrust
			var is_counter := attack_id == "guard_counter"

			if attack_phase == "windup":
				target_body_pos.y = -0.14
				target_body_scale = Vector3(1.08, 0.90, 1.06)
				l_knee = Vector3(0.58, 0.0, 0.0)
				r_knee = Vector3(0.58, 0.0, 0.0)
				l_leg = Vector3(-0.35, 0.0, 0.10)
				r_leg = Vector3(0.35, 0.0, -0.10)
				if is_heavy_slam:
					target_body_pos.y = 0.22
					target_body_rot.x = -0.26
					target_torso_rot.y = -0.35
					r_arm = Vector3(-2.92, -0.12, -0.22)
					l_arm = Vector3(-2.65, 0.18, 0.22)
					r_elbow = Vector3(-0.32, 0.0, 0.0)
					l_elbow = Vector3(-0.48, 0.0, 0.0)
					if is_sword_move:
						r_hand_rot = Vector3(0.65, 0.0, 0.0)
				elif is_heavy_sweep:
					target_body_pos.y = -0.18
					target_torso_rot.y = -1.12
					r_arm = Vector3(-1.32, -1.18, -0.18)
					r_elbow = Vector3(-0.45, 0.0, 0.0)
					l_arm = Vector3(-0.88, 0.55, 0.24)
					l_elbow = Vector3(-1.45, 0.0, 0.0)
					if is_sword_move:
						r_hand_rot = Vector3(1.30, 0.0, 0.0)
				elif is_upper:
					target_body_pos.y = -0.22
					l_knee = Vector3(0.92, 0.0, 0.0)
					r_knee = Vector3(0.92, 0.0, 0.0)
					target_torso_rot.y = -0.75
					r_arm = Vector3(0.25, -0.15, -0.22)
					r_elbow = Vector3(-1.55, 0.0, 0.0)
					l_arm = Vector3(-0.90, 0.35, 0.18)
					l_elbow = Vector3(-1.45, 0.0, 0.0)
					if is_sword_move:
						r_hand_rot = Vector3(1.15, 0.0, 0.0)
				elif is_sword_move:
					if is_c2:
						target_torso_rot.y = 0.85
						r_arm = Vector3(-1.15, 1.05, 0.0)
						r_elbow = Vector3(-0.55, 0.0, 0.0)
					else:
						target_torso_rot.y = -0.85
						r_arm = Vector3(-1.15, -1.05, 0.0)
						r_elbow = Vector3(-0.45, 0.0, 0.0)
					r_hand_rot = Vector3(1.25, 0.0, 0.0)
					if weapon_archetype == "dual_sword":
						l_arm = Vector3(-1.15, 1.05, 0.0)
						l_elbow = Vector3(-0.55, 0.0, 0.0)
						l_hand_rot = Vector3(1.25, 0.0, 0.0)
					else:
						l_arm = Vector3(-0.65, 0.45, 0.22)
						l_elbow = Vector3(-1.45, 0.0, 0.0)
				elif is_kick:
					target_torso_rot.y = -0.65
					r_leg = Vector3(-0.95, 0.0, -0.25)
					r_knee = Vector3(1.55, 0.0, 0.0)
					l_knee = Vector3(0.55, 0.0, 0.0)
					l_arm = Vector3(-0.85, 0.42, 0.22)
					r_arm = Vector3(-0.65, -0.35, -0.20)
					l_elbow = Vector3(-1.65, 0.0, 0.0)
					r_elbow = Vector3(-1.65, 0.0, 0.0)
				elif is_c2 or is_thrust:
					target_torso_rot.y = -0.72
					r_arm = Vector3(-0.30, -0.20, -0.18)
					r_elbow = Vector3(-1.78, 0.0, 0.0)
					l_arm = Vector3(-0.95, 0.30, 0.12)
					l_elbow = Vector3(-1.35, 0.0, 0.0)
				else:
					target_torso_rot.y = 0.58
					l_arm = Vector3(-0.35, 0.22, 0.16)
					l_elbow = Vector3(-1.78, 0.0, 0.0)
					r_arm = Vector3(-0.85, -0.28, -0.14)
					r_elbow = Vector3(-1.68, 0.0, 0.0)
			elif attack_phase == "active":
				if _prev_attack_phase != "active" or phase_progress < 0.22:
					instant_snap = true
				blend_spd = 30.0
				if is_counter:
					target_body_scale = Vector3(1.16, 0.92, 1.16)
					l_arm = Vector3(-1.55, 0.0, 1.15)
					r_arm = Vector3(-1.55, 0.0, -1.15)
					l_elbow = Vector3(-0.15, 0.0, 0.0)
					r_elbow = Vector3(-0.15, 0.0, 0.0)
					l_knee = Vector3(0.45, 0.0, 0.0)
					r_knee = Vector3(0.45, 0.0, 0.0)
				elif is_heavy_slam:
					target_body_pos = Vector3(0.0, -0.18, 0.34)
					target_body_rot.x = 0.44
					target_torso_rot.y = 0.52
					target_body_scale = Vector3(1.12, 0.88, 1.14)
					r_arm = Vector3(-0.92, 0.35, -0.10)
					l_arm = Vector3(-0.92, -0.25, 0.14)
					r_elbow = Vector3(-0.18, 0.0, 0.0)
					l_elbow = Vector3(-0.28, 0.0, 0.0)
					if is_sword_move:
						r_hand_rot = Vector3(1.58, 0.0, 0.0)
					if phase_progress < 0.45:
						r_arm_scale = Vector3(0.95, 1.38, 0.95)
					l_leg = Vector3(-0.58, 0.0, 0.10)
					l_knee = Vector3(0.75, 0.0, 0.0)
					r_leg = Vector3(0.54, 0.0, -0.10)
					r_knee = Vector3(0.48, 0.0, 0.0)
				elif is_heavy_sweep:
					target_body_pos = Vector3(0.0, -0.08, 0.28)
					target_body_rot.x = 0.28
					target_torso_rot.y = 1.05
					target_body_scale = Vector3(1.06, 0.96, 1.12)
					r_arm = Vector3(-1.55, 0.82, -0.06)
					r_elbow = Vector3(-0.08, 0.0, 0.0)
					if is_sword_move:
						r_hand_rot = Vector3(1.38, 0.0, 0.0)
					if phase_progress < 0.45:
						r_arm_scale = Vector3(0.94, 1.34, 0.94)
					l_arm = Vector3(0.42, 0.38, 0.26)
					l_elbow = Vector3(-1.35, 0.0, 0.0)
					l_leg = Vector3(-0.52, 0.0, 0.10)
					l_knee = Vector3(0.55, 0.0, 0.0)
					r_leg = Vector3(0.48, 0.0, -0.10)
					r_knee = Vector3(0.32, 0.0, 0.0)
				elif is_upper:
					target_body_pos.y = 0.26
					target_body_rot.x = -0.20
					target_torso_rot.y = 0.72
					target_body_scale = Vector3(0.92, 1.14, 0.94)
					r_arm = Vector3(-2.78, 0.12, -0.10)
					r_elbow = Vector3(-0.12, 0.0, 0.0)
					if is_sword_move:
						r_hand_rot = Vector3(1.05, 0.0, 0.0)
					if phase_progress < 0.35:
						r_arm_scale = Vector3(0.92, 1.22, 0.92)
					l_arm = Vector3(0.35, 0.20, 0.25)
					l_elbow = Vector3(-1.45, 0.0, 0.0)
					r_leg = Vector3(-1.15, 0.0, -0.06)
					r_knee = Vector3(1.38, 0.0, 0.0)
					l_leg = Vector3(0.35, 0.0, 0.08)
					l_knee = Vector3(0.18, 0.0, 0.0)
				elif is_kick:
					target_body_pos.y = 0.08
					target_body_rot = Vector3(-0.18 if attack_id != "air_x" else 0.52, 0.0, 0.36)
					target_torso_rot.y = 1.05
					target_body_scale = Vector3(1.04, 0.96, 1.10)
					r_leg = Vector3(-1.58, 0.0, -0.52)
					r_knee = Vector3(0.06, 0.0, 0.0)
					l_leg = Vector3(0.18, 0.0, 0.10)
					l_knee = Vector3(0.32, 0.0, 0.0)
					l_arm = Vector3(-0.85, 0.45, 0.22)
					l_elbow = Vector3(-1.65, 0.0, 0.0)
					r_arm = Vector3(-0.45, -0.35, -0.25)
					r_elbow = Vector3(-1.60, 0.0, 0.0)
				elif is_sword_move:
					target_body_pos = Vector3(0.0, -0.06, 0.18)
					target_body_rot.x = 0.22
					l_leg = Vector3(-0.45, 0.0, 0.08)
					l_knee = Vector3(0.48, 0.0, 0.0)
					r_leg = Vector3(0.42, 0.0, -0.08)
					r_knee = Vector3(0.38, 0.0, 0.0)
					r_hand_rot = Vector3(1.32, 0.0, 0.0)
					r_elbow = Vector3(-0.12, 0.0, 0.0)
					if is_c2:
						target_torso_rot.y = -0.62
						r_arm = Vector3(-1.45, -0.45, 0.0)
					else:
						target_torso_rot.y = 0.58
						r_arm = Vector3(-1.45, 0.45, 0.0)
					if phase_progress < 0.35:
						r_arm_scale = Vector3(0.92, 1.20, 0.92)
					if weapon_archetype == "dual_sword":
						l_arm = Vector3(-1.45, -0.72, 0.0)
						l_elbow = Vector3(-0.12, 0.0, 0.0)
						l_hand_rot = Vector3(1.32, 0.0, 0.0)
					else:
						l_arm = Vector3(0.35, 0.35, 0.25)
						l_elbow = Vector3(-1.45, 0.0, 0.0)
				elif is_thrust:
					target_body_pos = Vector3(0.0, -0.06, 0.22)
					target_body_rot.x = 0.24
					target_torso_rot.y = -0.82
					r_arm = Vector3(-1.58, 0.14, -0.02)
					r_elbow = Vector3(-0.05, 0.0, 0.0)
					l_arm = Vector3(0.35, 0.25, 0.20)
					l_elbow = Vector3(-1.55, 0.0, 0.0)
					if attack_id in ["a_b_bazooka", "z_final_spark", "a_s_kaido_bolo"]:
						target_torso_rot.y = 0.0
						l_arm = Vector3(-1.58, -0.12, 0.02)
						l_elbow = Vector3(-0.05, 0.0, 0.0)
					l_leg = Vector3(-0.48, 0.0, 0.08)
					l_knee = Vector3(0.48, 0.0, 0.0)
					r_leg = Vector3(0.45, 0.0, -0.08)
					r_knee = Vector3(0.25, 0.0, 0.0)
				elif is_flurry and not is_sword_move:
					var fl := sin(_anim_time * 52.0)
					target_body_pos = Vector3(0.0, -0.04, 0.24)
					target_body_rot.x = 0.28
					target_torso_rot.y = fl * 0.65
					l_arm = Vector3(-1.62 + fl * 0.25, -0.12, 0.06)
					r_arm = Vector3(-1.62 - fl * 0.25, 0.12, -0.06)
					l_elbow = Vector3(lerpf(-1.55, -0.06, maxf(0.0, fl)), 0.0, 0.0)
					r_elbow = Vector3(lerpf(-1.55, -0.06, maxf(0.0, -fl)), 0.0, 0.0)
					l_arm_scale = Vector3(0.95, 1.44 if fl > 0.0 else 1.0, 0.95)
					r_arm_scale = Vector3(0.95, 1.44 if fl <= 0.0 else 1.0, 0.95)
				elif is_c2:
					target_body_pos = Vector3(0.0, -0.06, 0.24)
					target_body_rot.x = 0.28
					target_torso_rot.y = -0.92
					target_body_scale = Vector3(0.95, 1.02, 1.12)
					r_arm = Vector3(-1.62, 0.16, -0.04)
					r_elbow = Vector3(-0.04, 0.0, 0.0)
					if phase_progress < 0.55:
						r_arm_scale = Vector3(0.96, 1.52, 0.96)
					l_arm = Vector3(-0.78, 0.42, 0.18)
					l_elbow = Vector3(-1.72, 0.0, 0.0)
					l_leg = Vector3(-0.48, 0.0, 0.08)
					l_knee = Vector3(0.48, 0.0, 0.0)
					r_leg = Vector3(0.45, 0.0, -0.08)
					r_knee = Vector3(0.25, 0.0, 0.0)
				else:
					target_body_pos = Vector3(0.0, -0.05, 0.22)
					target_body_rot.x = 0.26
					target_torso_rot.y = 0.86
					target_body_scale = Vector3(0.95, 1.02, 1.10)
					l_arm = Vector3(-1.62, -0.16, 0.04)
					l_elbow = Vector3(-0.04, 0.0, 0.0)
					if phase_progress < 0.55:
						l_arm_scale = Vector3(0.96, 1.52, 0.96)
					r_arm = Vector3(-0.78, -0.42, -0.18)
					r_elbow = Vector3(-1.72, 0.0, 0.0)
					if is_c3:
						target_torso_rot.y = -0.96
						r_arm = Vector3(-1.62, 0.14, -0.04)
						r_elbow = Vector3(-0.04, 0.0, 0.0)
						r_arm_scale = Vector3(0.98, 1.58, 0.98)
						l_arm = Vector3(-0.65, 0.42, 0.20)
						l_arm_scale = Vector3.ONE
					l_leg = Vector3(-0.45, 0.0, 0.08)
					l_knee = Vector3(0.46, 0.0, 0.0)
					r_leg = Vector3(0.42, 0.0, -0.08)
					r_knee = Vector3(0.25, 0.0, 0.0)
					if attack_id in ["z_flame", "z_gatling"]:
						var flurry := sin(_anim_time * 48.0)
						target_torso_rot.y = flurry * 0.45
						l_arm = Vector3(-1.55 + flurry * 0.22, 0.0, 0.08)
						r_arm = Vector3(-1.55 - flurry * 0.22, 0.0, -0.08)
						l_elbow = Vector3(lerpf(-1.55, -0.08, maxf(0.0, flurry)), 0.0, 0.0)
						r_elbow = Vector3(lerpf(-1.55, -0.08, maxf(0.0, -flurry)), 0.0, 0.0)
			else: # recovery
				blend_spd = 18.0
				var rec := clampf(phase_progress if phase_progress > 0.0 else attack_progress, 0.0, 1.0)
				target_torso_rot.y = lerpf(0.42, 0.28, rec)
				target_body_pos.y = lerpf(-0.08, -0.05, rec)
				l_arm = Vector3(-0.82, 0.32, 0.18)
				r_arm = Vector3(-0.72, -0.28, -0.16)
				l_elbow = Vector3(-1.52, 0.0, 0.0)
				r_elbow = Vector3(-1.60, 0.0, 0.0)
				l_knee = Vector3(0.36, 0.0, 0.0)
				r_knee = Vector3(0.36, 0.0, 0.0)
				if weapon_archetype in ["sword", "dual_sword", "heavy"]:
					r_elbow = Vector3(-1.35, 0.0, 0.0)
					r_hand_rot = Vector3(lerpf(1.45, 1.18, rec), 0.0, 0.0)
					if weapon_archetype == "dual_sword":
						l_elbow = Vector3(-1.35, 0.0, 0.0)
						l_hand_rot = Vector3(lerpf(1.45, 1.05, rec), 0.0, 0.0)

	if _hit_reaction_timer > 0.0 and state != 4 and _choreographer != null:
		var hit_prog: float = clampf(1.0 - (_hit_reaction_timer / maxf(_hit_reaction_duration, 0.01)), 0.0, 1.0)
		_choreographer.evaluate(
			delta,
			_anim_time,
			state,
			is_on_floor,
			move_speed_ratio,
			attack_phase,
			attack_id,
			attack_progress,
			weapon_archetype,
			phase_progress,
			"",
			_hit_reaction_kind,
			hit_prog,
			_hit_reaction_dir,
			_hit_reaction_intensity
		)
		target_body_pos = _choreographer.out_body_pos
		target_body_rot = _choreographer.out_body_rot
		target_body_scale = _choreographer.out_body_scale
		if _modular_v3_active and _modular_assembler != null and _choreographer.last_used_mixamo_clip and _anim_player != null and not _anim_player.is_inside_tree() and _current_anim != "" and _anim_player.has_animation(_current_anim):
			_modular_assembler.apply_animation_tracks_direct(_anim_player.get_animation(_current_anim), _anim_player.current_animation_position)
		instant_snap = _choreographer.out_instant_snap
		blend_spd = _choreographer.out_blend_speed

	var allow_p_hover: bool = (_awakening_hover_y > 0.001 and state != 10 and state != 9)
	if allow_p_hover:
		target_body_pos.y += maxf(0.0, _awakening_hover_y + sin(_anim_time * 3.4) * 0.05)

	if _awakening_form == "susanoo" or _awakening_replace_human or _awakening_hide_human:
		target_body_pos = Vector3(0.0, _awakening_hover_y if allow_p_hover else 0.0, 0.0)
		target_body_rot = Vector3.ZERO
		target_torso_rot = Vector3.ZERO

	var blend := 0.88 if instant_snap else clampf(delta * blend_spd, 0.0, 1.0)
	body_pivot.position = body_pivot.position.lerp(target_body_pos, blend)
	body_pivot.rotation = body_pivot.rotation.lerp(target_body_rot, blend)
	body_pivot.scale = body_pivot.scale.lerp(target_body_scale, blend)
	torso_pivot.rotation = torso_pivot.rotation.lerp(target_torso_rot, blend)
	head_pivot.rotation = head_pivot.rotation.lerp(target_head_rot, blend)
	left_arm_pivot.rotation = left_arm_pivot.rotation.lerp(l_arm, blend)
	right_arm_pivot.rotation = right_arm_pivot.rotation.lerp(r_arm, blend)
	left_arm_pivot.scale = left_arm_pivot.scale.lerp(l_arm_scale, blend)
	right_arm_pivot.scale = right_arm_pivot.scale.lerp(r_arm_scale, blend)
	if left_elbow_pivot:
		left_elbow_pivot.rotation = left_elbow_pivot.rotation.lerp(l_elbow, blend)
	if right_elbow_pivot:
		right_elbow_pivot.rotation = right_elbow_pivot.rotation.lerp(r_elbow, blend)
	left_leg_pivot.rotation = left_leg_pivot.rotation.lerp(l_leg, blend)
	right_leg_pivot.rotation = right_leg_pivot.rotation.lerp(r_leg, blend)
	if left_knee_pivot:
		left_knee_pivot.rotation = left_knee_pivot.rotation.lerp(l_knee, blend)
	if right_knee_pivot:
		right_knee_pivot.rotation = right_knee_pivot.rotation.lerp(r_knee, blend)
	if left_hand_attach:
		left_hand_attach.rotation = left_hand_attach.rotation.lerp(l_hand_rot, blend)
	if right_hand_attach:
		right_hand_attach.rotation = right_hand_attach.rotation.lerp(r_hand_rot, blend)

func _update_awakening_animations(delta: float, state: int, attack_phase: String, attack_id: String) -> void:
	for ch_val in _awakening_chains:
		var ch: Dictionary = ch_val as Dictionary
		var nodes: Array = ch["nodes"]
		var base_rots: Array = ch["base_rots"]
		var ph: float = float(ch["phase"])
		var amp: float = float(ch["amp"])
		var spd: float = float(ch["speed"])
		var axis_mode: String = str(ch.get("axis", "both"))
		for si in nodes.size():
			var seg := nodes[si] as Node3D
			if is_instance_valid(seg):
				var br: Vector3 = base_rots[si]
				var sway: float = sin(_anim_time * spd + ph - float(si) * 0.85) * amp
				if axis_mode == "yaw":
					seg.rotation = Vector3(br.x, br.y + sway, br.z + sway * 0.18)
				elif axis_mode == "pitch":
					seg.rotation = Vector3(br.x + sway, br.y, br.z)
				else:
					seg.rotation = Vector3(br.x + sway * 0.45, br.y + sway, br.z + sway * 0.25)
	for orb_idx in _awakening_orbiters.size():
		var orb := _awakening_orbiters[orb_idx] as Node3D
		if is_instance_valid(orb):
			if orb.has_meta("orbit_spin"):
				var spin_v: float = delta * float(orb.get_meta("orbit_spin"))
				var spin_axis: String = str(orb.get_meta("orbit_axis", "z")) if orb.has_meta("orbit_axis") else "z"
				if spin_axis == "y":
					orb.rotation.y += spin_v
				elif spin_axis == "x":
					orb.rotation.x += spin_v
				else:
					orb.rotation.z += spin_v
			if orb.has_meta("hover_y"):
				var by: float = float(orb.get_meta("hover_y"))
				var h_amp: float = float(orb.get_meta("hover_amp")) if orb.has_meta("hover_amp") else 0.045
				orb.position.y = by + sin(_anim_time * 4.2 + float(orb_idx) * 1.1) * h_amp
	if _awakening_custom_animate.is_valid():
		_awakening_custom_animate.call(_anim_time, delta, state, attack_phase, attack_id, _awakening_anim_parts)

func _make_emissive_awakening_mat(col: Color, alpha: float = 0.88, energy: float = 2.4) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(col.r, col.g, col.b, alpha)
	m.emission_enabled = true
	m.emission = col
	m.emission_energy_multiplier = energy
	if alpha < 0.99:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m

func get_awakening_rig_scale() -> float:
	return _awakening_rig_scale

func _resolve_active_stance_profile() -> String:
	if _awakening_hide_human or _awakening_replace_human:
		return ""
	if _body_morph_id != "":
		if _body_weapon_id == BODY_MORPH.WEAPON_SWORD:
			return "lol_yasuo"
		if _body_morph_id == BODY_MORPH.BODY_AGILE:
			return "lol_zed"
		if _body_morph_id == BODY_MORPH.BODY_BALANCED:
			return "lol_leesin"
		return ""
	return _get_lol_stance_profile(_active_acc_id)

static func _get_lol_stance_profile(acc_id: int) -> String:
	match acc_id:
		CharacterStyleData.AccessoryId.LOL_ZED:
			return "lol_zed"
		CharacterStyleData.AccessoryId.LOL_LEESIN:
			return "lol_leesin"
		CharacterStyleData.AccessoryId.LOL_YASUO:
			return "lol_yasuo"
		CharacterStyleData.AccessoryId.LOL_LUX:
			return "lol_lux"
		CharacterStyleData.AccessoryId.OP_KAIDO:
			return "op_kaido"
		CharacterStyleData.AccessoryId.OP_LAW:
			return "op_law"
		CharacterStyleData.AccessoryId.OP_SHANKS:
			return "op_shanks"
		CharacterStyleData.AccessoryId.RUBBER_FIST:
			return "op_luffy"
	return ""

func _ensure_gimmick_rig() -> void:
	if _hero_gimmick_rig != null and is_instance_valid(_hero_gimmick_rig):
		return
	var rig := HERO_GIMMICK_RIG.new()
	add_child(rig)
	rig.ensure_built()
	_hero_gimmick_rig = rig

func get_hero_gimmick_rig() -> HeroGimmickRig:
	_ensure_gimmick_rig()
	return _hero_gimmick_rig

func set_gimmick_preview(overrides: Dictionary) -> void:
	_gimmick_preview = overrides.duplicate()

func clear_gimmick_preview() -> void:
	_gimmick_preview.clear()

func _cache_gimmick_bones() -> void:
	_gimmick_bone_arm_r = -1
	_gimmick_bone_arm_l = -1
	_gimmick_bone_hip_r = -1
	_gimmick_bone_head = -1
	if _skeleton == null:
		return
	for b_cand in ["DEF-upper_arm.R", "RightUpperArm", "J_Bip_R_UpperArm", "mixamorig:RightArm"]:
		var bi: int = _skeleton.find_bone(b_cand)
		if bi >= 0:
			_gimmick_bone_arm_r = bi
			break
	for b_cand in ["DEF-upper_arm.L", "LeftUpperArm", "J_Bip_L_UpperArm", "mixamorig:LeftArm"]:
		var bi: int = _skeleton.find_bone(b_cand)
		if bi >= 0:
			_gimmick_bone_arm_l = bi
			break
	for b_cand in ["DEF-thigh.R", "RightUpperLeg", "J_Bip_R_UpperLeg", "mixamorig:RightUpLeg"]:
		var bi: int = _skeleton.find_bone(b_cand)
		if bi >= 0:
			_gimmick_bone_hip_r = bi
			break
	for b_cand in HEAD_BONE_CANDIDATES:
		var bi: int = _skeleton.find_bone(b_cand)
		if bi >= 0:
			_gimmick_bone_head = bi
			break

func _get_gimmick_bone_local(bone_idx: int, fallback: Vector3) -> Vector3:
	if _skeleton == null or bone_idx < 0:
		return fallback
	var p: Vector3 = _skeleton.get_bone_global_pose(bone_idx).origin
	if _modular_v3_active and _modular_assembler != null:
		var cur_n: Node = _skeleton
		while cur_n != null and cur_n != body_pivot:
			if cur_n is Node3D:
				p = (cur_n as Node3D).transform * p
			cur_n = cur_n.get_parent()
		return p
	if _custom_modular_active or _body_morph_id != "":
		p = _skeleton.transform * p
	if _glb_root != null and _glb_root != _skeleton:
		p = _glb_root.transform * p
	return p

func _resolve_fighter_owner() -> Node:
	if _fighter_owner != null and is_instance_valid(_fighter_owner):
		return _fighter_owner
	var cur: Node = get_parent()
	for _depth in 3:
		if cur == null:
			break
		if cur.get("active_rubber_stretch_len") != null or cur.get("hit_reaction_kind") != null or cur.get("wakeup_invincible_timer") != null:
			_fighter_owner = cur
			return cur
		cur = cur.get_parent()
	return null

func _collect_gimmick_telemetry(fighter: Node) -> void:
	if fighter != null:
		var rl: Variant = fighter.get("active_rubber_stretch_len")
		_gimmick_telemetry["active_rubber_stretch_len"] = float(rl) if (rl is float or rl is int) else 0.0
		var rlimb: Variant = fighter.get("active_rubber_limb")
		_gimmick_telemetry["active_rubber_limb"] = String(rlimb) if rlimb is String else "right_arm"
		var g3: Variant = fighter.get("active_gear3_inflate")
		_gimmick_telemetry["active_gear3_inflate"] = bool(g3) if g3 is bool else false
		var g2: Variant = fighter.get("active_gear2_steam")
		_gimmick_telemetry["active_gear2_steam"] = bool(g2) if g2 is bool else false

		var zp: Variant = fighter.get("active_zed_shadow_pos")
		_gimmick_telemetry["active_zed_shadow_pos"] = zp if zp is Vector3 else Vector3.ZERO
		var zf: Variant = fighter.get("active_zed_shadow_facing")
		_gimmick_telemetry["active_zed_shadow_facing"] = zf if zf is Vector3 else Vector3(0.0, 0.0, 1.0)
		var zt: Variant = fighter.get("active_zed_shadow_timer")
		_gimmick_telemetry["active_zed_shadow_timer"] = float(zt) if (zt is float or zt is int) else 0.0
		var zat: Variant = fighter.get("active_zed_shadow_attack_timer")
		_gimmick_telemetry["active_zed_shadow_attack_timer"] = float(zat) if (zat is float or zat is int) else 0.0

		var lp: Variant = fighter.get("active_law_room_pos")
		_gimmick_telemetry["active_law_room_pos"] = lp if lp is Vector3 else Vector3.ZERO
		var lr: Variant = fighter.get("active_law_room_radius")
		_gimmick_telemetry["active_law_room_radius"] = float(lr) if (lr is float or lr is int) else 5.2
		var lt: Variant = fighter.get("active_law_room_timer")
		_gimmick_telemetry["active_law_room_timer"] = float(lt) if (lt is float or lt is int) else 0.0

		var mp: Variant = fighter.get("active_leesin_mark_target_pos")
		_gimmick_telemetry["active_leesin_mark_target_pos"] = mp if mp is Vector3 else Vector3.ZERO
		var mt: Variant = fighter.get("active_leesin_mark_timer")
		_gimmick_telemetry["active_leesin_mark_timer"] = float(mt) if (mt is float or mt is int) else 0.0
	else:
		_gimmick_telemetry["active_rubber_stretch_len"] = 0.0
		_gimmick_telemetry["active_rubber_limb"] = "right_arm"
		_gimmick_telemetry["active_gear3_inflate"] = false
		_gimmick_telemetry["active_gear2_steam"] = false
		_gimmick_telemetry["active_zed_shadow_timer"] = 0.0
		_gimmick_telemetry["active_law_room_timer"] = 0.0
		_gimmick_telemetry["active_leesin_mark_timer"] = 0.0

	if not _gimmick_preview.is_empty():
		for k in _gimmick_preview:
			_gimmick_telemetry[k] = _gimmick_preview[k]

static func _acc_provides_own_full_hair(acc_id: int) -> bool:
	return acc_id in [
		CharacterStyleData.AccessoryId.CYBER_BLADE,
		CharacterStyleData.AccessoryId.LIGHTNING_CLAW,
		CharacterStyleData.AccessoryId.WIND_KATANA,
		CharacterStyleData.AccessoryId.RASENGAN_SCROLL,
		CharacterStyleData.AccessoryId.ADMIRAL_ICE,
		CharacterStyleData.AccessoryId.ADMIRAL_LIGHT,
		CharacterStyleData.AccessoryId.OP_SHANKS,
		CharacterStyleData.AccessoryId.NARUTO_PAIN,
		CharacterStyleData.AccessoryId.LOL_YASUO,
		CharacterStyleData.AccessoryId.LOL_LEESIN,
		CharacterStyleData.AccessoryId.LOL_ZED,
		CharacterStyleData.AccessoryId.LOL_LUX,
	]

func _set_human_body_visible(vis: bool) -> void:
	if _modular_v3_active:
		if _glb_root:
			_glb_root.visible = false
		if _modular_assembler:
			_modular_assembler.visible = vis
		if _face_patch_mesh_inst:
			_face_patch_mesh_inst.visible = false
		if style_ornament_root:
			style_ornament_root.visible = false
	else:
		if _modular_assembler:
			_modular_assembler.visible = false
		if _glb_root:
			_glb_root.visible = vis
		if _face_patch_mesh_inst:
			_face_patch_mesh_inst.visible = (vis and not _is_vroid_or_external_mesh)
		if style_ornament_root:
			if _custom_modular_active or _body_morph_id != "":
				style_ornament_root.visible = (vis and not _is_vroid_or_external_mesh and _custom_wants_hair)
			else:
				style_ornament_root.visible = (vis and not _is_vroid_or_external_mesh and not _acc_provides_own_full_hair(_active_acc_id))
	if head_pivot:
		head_pivot.visible = vis
	if accessory_head_attach:
		accessory_head_attach.visible = vis
	if accessory_back_attach:
		accessory_back_attach.visible = vis
	if accessory_torso_attach:
		accessory_torso_attach.visible = vis
	if left_hand_attach:
		left_hand_attach.visible = vis
	if right_hand_attach:
		right_hand_attach.visible = vis
	if left_foot_attach:
		left_foot_attach.visible = vis
	if right_foot_attach:
		right_foot_attach.visible = vis
	if left_arm_pivot:
		left_arm_pivot.visible = vis
	if right_arm_pivot:
		right_arm_pivot.visible = vis
	if left_leg_pivot:
		left_leg_pivot.visible = vis
	if right_leg_pivot:
		right_leg_pivot.visible = vis
	if torso_pivot:
		for ch in torso_pivot.get_children():
			if ch is MeshInstance3D:
				(ch as MeshInstance3D).visible = vis

func apply_accessory_visuals(acc_id: int, acc_col: Color, held_item_visual: Node3D = null) -> bool:
	build()
	if _custom_modular_active or _body_morph_id != "" or _modular_v3_active:
		_body_morph_id = ""
		_body_weapon_id = BODY_MORPH.WEAPON_BARE
		_clear_custom_modular_rig_state()
		_restore_base_glb_rig_from_modular_v3()
	_active_acc_id = acc_id
	if _choreographer != null:
		_choreographer.stance_profile = _get_lol_stance_profile(acc_id)
	if style_ornament_root != null and (_glb_root == null or _glb_root.visible):
		style_ornament_root.visible = (not _is_vroid_or_external_mesh and not _acc_provides_own_full_hair(_active_acc_id))
	if _face_patch_mesh_inst != null:
		_cur_face_expr = "neutral"
		_custom_neutral_face_path = ""
		_face_patch_mesh_inst.material_override = RIG_BUILDER.get_cached_face_mat(_get_face_tex_path_for_accessory(acc_id))
	if _awakening_form == "" and not _saved_style_cfg.is_empty():
		_apply_style_uniforms_only(_saved_style_id, _saved_style_cfg)
	var sockets: Dictionary = {
		"left_hand": left_hand_attach,
		"right_hand": right_hand_attach,
		"head": accessory_head_attach,
		"back": accessory_back_attach,
		"torso": accessory_torso_attach,
	}

	if _active_acc_key != "" and _accessory_pool.has(_active_acc_key):
		var prev_entry: Dictionary = _accessory_pool[_active_acc_key]
		var prev_s: Dictionary = prev_entry.get("sockets", {})
		for sname in prev_s.keys():
			var sock: Node3D = sockets.get(sname, null)
			if sock == null:
				continue
			for pnode in prev_s[sname]:
				if is_instance_valid(pnode) and pnode != held_item_visual and (pnode as Node).get_parent() == sock:
					sock.remove_child(pnode as Node)
		_active_acc_key = ""

	for sname in sockets.keys():
		var sock: Node3D = sockets[sname]
		if sock == null:
			continue
		for child in sock.get_children():
			if child != held_item_visual:
				sock.remove_child(child)
				child.queue_free()

	var pool_key := "%d_%s" % [acc_id, acc_col.to_html()]
	if _accessory_pool.has(pool_key):
		var entry: Dictionary = _accessory_pool[pool_key]
		var p_sockets: Dictionary = entry.get("sockets", {})
		for sname in p_sockets.keys():
			var sock: Node3D = sockets.get(sname, null)
			if sock == null:
				continue
			for pnode in p_sockets[sname]:
				if is_instance_valid(pnode):
					var pn := pnode as Node
					if pn.get_parent() != sock:
						sock.add_child(pn)
					if pn is Node3D:
						(pn as Node3D).visible = true
		_active_acc_key = pool_key
		_cached_weapon_tip_z = float(entry.get("weapon_tip_z", 0.24))
		_cached_left_weapon_tip_z = float(entry.get("left_weapon_tip_z", 0.24))
		return bool(entry.get("built", true))

	var built: bool = RIG_DISPATCHER.build_accessory(acc_id, acc_col, sockets)
	var acc_pal: Dictionary = HERO_COLOR_SCRIPT.get_mercenary_palette(acc_id)
	var cap_sockets: Dictionary = {}
	for sname in sockets.keys():
		var sock: Node3D = sockets[sname]
		if sock == null:
			continue
		_apply_lookdev_to_subtree(sock, acc_pal, held_item_visual, sname)
		_disable_shadows_recursive(sock)
		var arr: Array = []
		for ch in sock.get_children():
			if ch != held_item_visual and not ch.is_queued_for_deletion():
				arr.append(ch)
		cap_sockets[sname] = arr

	_cached_weapon_tip_z = _collect_max_local_z(right_hand_attach, Transform3D.IDENTITY) if right_hand_attach != null else 0.24
	_cached_left_weapon_tip_z = _collect_max_local_z(left_hand_attach, Transform3D.IDENTITY) if left_hand_attach != null else 0.24
	_accessory_pool[pool_key] = {
		"built": built,
		"sockets": cap_sockets,
		"weapon_tip_z": _cached_weapon_tip_z,
		"left_weapon_tip_z": _cached_left_weapon_tip_z,
	}
	_active_acc_key = pool_key
	return built

func _collect_max_local_z(node: Node, rel_xform: Transform3D) -> float:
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
		max_z = maxf(max_z, _collect_max_local_z(n3, ch_xform))
	return max_z

func _capture_awk_xforms(node: Node, out: Array) -> void:
	if node is Node3D:
		var n3 := node as Node3D
		out.append([n3, n3.position, n3.rotation, n3.scale, n3.visible])
	for ch in node.get_children():
		_capture_awk_xforms(ch, out)

func set_awakening_form(form_id: String, accent_col: Color = Color(1.0, 0.55, 0.1), accessory_id: int = -1) -> void:
	build()
	for am in _awakening_fx_mats:
		if is_instance_valid(am):
			am.set_shader_parameter("flash_amount", 0.0)
			am.set_shader_parameter("freeze_amount", 0.0)

	_awakening_form = form_id
	_awakening_chains.clear()
	_awakening_orbiters.clear()
	_awakening_anim_parts.clear()
	_awakening_fx_mats.clear()
	_awakening_custom_animate = Callable()
	_awakening_hover_y = 0.0
	_awakening_hide_human = false
	_awakening_replace_human = false
	_awakening_rig_scale = 1.0

	if awakening_rig_root:
		if _active_awk_key != "" and _awakening_pool.has(_active_awk_key):
			var prev_nodes: Array = _awakening_pool[_active_awk_key].get("nodes", [])
			for pn in prev_nodes:
				if is_instance_valid(pn) and (pn as Node).get_parent() == awakening_rig_root:
					awakening_rig_root.remove_child(pn as Node)
			_active_awk_key = ""
		for c in awakening_rig_root.get_children():
			awakening_rig_root.remove_child(c)
			c.queue_free()

	if form_id == "":
		_set_human_body_visible(true)
		if _body_morph_id != "":
			var b_pal := BODY_MORPH.get_body_palette(_body_morph_id)
			if not b_pal.is_empty():
				_apply_palette_to_rig_mats(b_pal)
			if _modular_v3_active and _modular_assembler != null:
				_modular_toon_mats = _modular_assembler.apply_body_palette_lookdev(_body_morph_id, b_pal, _modular_assembler.get_loaded_gender() == "male")
			return
		if _custom_modular_active:
			_apply_custom_clothing_palette_and_meshes(str(_custom_modular_cfg.get("top_id", "none")), str(_custom_modular_cfg.get("bottom_id", "none")))
			return
		if not _saved_style_cfg.is_empty():
			_apply_style_uniforms_only(_saved_style_id, _saved_style_cfg)
		elif _skin_mat:
			_skin_mat.set_shader_parameter("albedo_color", Color(0.93, 0.74, 0.60))
			_skin_mat.set_shader_parameter("rim_color", Color(0.94, 0.72, 0.58))
		return

	# Reset base palette before applying new stage/form palette
	if not _saved_style_cfg.is_empty():
		_apply_style_uniforms_only(_saved_style_id, _saved_style_cfg)
	elif _skin_mat:
		_skin_mat.set_shader_parameter("albedo_color", Color(0.93, 0.74, 0.60))

	var awk_key := "%s_%d_%s" % [form_id, accessory_id, accent_col.to_html()]
	var res: Dictionary
	if _awakening_pool.has(awk_key):
		var aentry: Dictionary = _awakening_pool[awk_key]
		res = aentry["res"]
		var xforms: Array = aentry["xforms"]
		for xf_item in xforms:
			var n3: Node3D = xf_item[0]
			if is_instance_valid(n3):
				n3.position = xf_item[1]
				n3.rotation = xf_item[2]
				n3.scale = xf_item[3]
				n3.visible = xf_item[4]
		if awakening_rig_root:
			var nodes: Array = aentry["nodes"]
			for an in nodes:
				if is_instance_valid(an) and (an as Node).get_parent() != awakening_rig_root:
					awakening_rig_root.add_child(an as Node)
		for fm in aentry["fx_mats"]:
			if is_instance_valid(fm):
				var fsm := fm as ShaderMaterial
				fsm.set_shader_parameter("flash_amount", 0.0)
				fsm.set_shader_parameter("freeze_amount", 0.0)
				_awakening_fx_mats.append(fsm)
	else:
		if form_id == "core_aura":
			res = _build_core_aura_awakening(awakening_rig_root, accent_col)
		else:
			res = RIG_DISPATCHER.build_awakening(awakening_rig_root, self, form_id, accent_col, accessory_id)
		var built_nodes: Array = []
		var cap_xforms: Array = []
		if awakening_rig_root:
			_disable_shadows_recursive(awakening_rig_root)
			_collect_awakening_shader_mats(awakening_rig_root)
			for ch in awakening_rig_root.get_children():
				if not ch.is_queued_for_deletion():
					built_nodes.append(ch)
					_capture_awk_xforms(ch, cap_xforms)
		var saved_fx: Array = []
		for am in _awakening_fx_mats:
			saved_fx.append(am)
		_awakening_pool[awk_key] = {
			"res": res,
			"nodes": built_nodes,
			"xforms": cap_xforms,
			"fx_mats": saved_fx,
		}
	_active_awk_key = awk_key

	_awakening_hide_human = bool(res.get("hide_human_body", false))
	_awakening_replace_human = bool(res.get("replace_human_visual", false))
	_awakening_rig_scale = float(res.get("rig_scale", 1.06))
	_awakening_hover_y = float(res.get("hover_y", 0.0))
	var ch_arr: Array = res.get("chains", [])
	_awakening_chains = ch_arr
	var orb_arr: Array = res.get("orbiters", [])
	_awakening_orbiters = orb_arr
	var ap_dict: Dictionary = res.get("anim_parts", {})
	_awakening_anim_parts = ap_dict
	var ca_val: Variant = res.get("custom_animate", Callable())
	if ca_val is Callable:
		_awakening_custom_animate = ca_val as Callable

	var pal: Dictionary = res.get("palette", {})
	if pal.has("primary"):
		var ap_col := HERO_COLOR_SCRIPT.sanitize_painterly_color(pal["primary"] as Color)
		_primary_mat.set_shader_parameter("albedo_color", ap_col)
		if _primary_outline_mat != null:
			_primary_outline_mat.set_shader_parameter("outline_color", HERO_COLOR_SCRIPT.pick_outline_ink_for_color(ap_col, HERO_COLOR_SCRIPT.SURFACE_CLOTH))
			_primary_outline_mat.set_shader_parameter("surface_albedo_hint", ap_col)
	if pal.has("rim"):
		_primary_mat.set_shader_parameter("rim_color", pal["rim"])
	if pal.has("secondary"):
		_secondary_mat.set_shader_parameter("albedo_color", HERO_COLOR_SCRIPT.sanitize_painterly_color(pal["secondary"] as Color))
	if pal.has("hair"):
		_hair_mat.set_shader_parameter("albedo_color", HERO_COLOR_SCRIPT.sanitize_painterly_color(pal["hair"] as Color))
	if pal.has("pants"):
		_pants_mat.set_shader_parameter("albedo_color", HERO_COLOR_SCRIPT.sanitize_painterly_color(pal["pants"] as Color))
	if pal.has("skin"):
		_skin_mat.set_shader_parameter("albedo_color", HERO_COLOR_SCRIPT.sanitize_painterly_color(pal["skin"] as Color))
	if pal.has("iris"):
		var ic: Color = pal["iris"]
		_iris_mat.albedo_color = ic
		_iris_mat.emission = ic
	if _use_glb_model and not _is_vroid_or_external_mesh:
		var awk_trim: Color = pal.get("secondary", Color(0.14, 0.15, 0.22))
		_sync_glb_region_uniforms(0.0 if pal.has("primary") else 1.0, awk_trim, 0.0, false)

	if _awakening_hide_human:
		_set_human_body_visible(false)
	elif _awakening_replace_human:
		_set_human_body_visible(false)
		if head_pivot:
			head_pivot.visible = _use_glb_model
	else:
		_set_human_body_visible(true)

func _collect_awakening_shader_mats(node: Node) -> void:
	if node == null:
		return
	if node is MeshInstance3D:
		var mat := (node as MeshInstance3D).material_override
		if mat is ShaderMaterial:
			var sm := mat as ShaderMaterial
			if not (sm in _awakening_fx_mats):
				_awakening_fx_mats.append(sm)
	for ch in node.get_children():
		_collect_awakening_shader_mats(ch)

func _disable_shadows_recursive(root_node: Node) -> void:
	if root_node == null:
		return
	if root_node is GeometryInstance3D:
		(root_node as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for ch in root_node.get_children():
		_disable_shadows_recursive(ch)

func _apply_flash_state(active: bool) -> void:
	var val: float = 0.22 if active else 0.0
	for m in _toon_mats:
		m.set_shader_parameter("flash_amount", val)
	for mm in _modular_toon_mats:
		if is_instance_valid(mm):
			mm.set_shader_parameter("flash_amount", val)
	if _modular_assembler != null:
		_modular_assembler.set_hit_flash_amount(val)
	for am in _awakening_fx_mats:
		if is_instance_valid(am):
			am.set_shader_parameter("flash_amount", val)

func _make_toon_mat(col: Color, rim_col: Color) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = TOON_SHADER
	var clean_col := HERO_COLOR_SCRIPT.sanitize_painterly_color(col)
	m.set_shader_parameter("albedo_color", clean_col)
	m.set_shader_parameter("rim_color", rim_col)
	m.set_shader_parameter("material_surface_type", HERO_COLOR_SCRIPT.SURFACE_CLOTH)
	m.set_shader_parameter("specular_strength", 0.05)
	m.set_shader_parameter("rim_strength", 0.14)
	_apply_cloth_ao_to_mat(m)
	m.next_pass = _get_cached_outline_mat(HERO_COLOR_SCRIPT.pick_outline_ink_for_color(clean_col, HERO_COLOR_SCRIPT.SURFACE_CLOTH), 0.017, clean_col)
	_toon_mats.append(m)
	return m

func _make_ephemeral_toon(col: Color) -> ShaderMaterial:
	var key := "eph:%s" % col.to_html()
	if _rig_static_mat_cache.has(key):
		return _rig_static_mat_cache[key]
	var m := ShaderMaterial.new()
	m.shader = TOON_SHADER
	var clean_col := HERO_COLOR_SCRIPT.sanitize_painterly_color(col)
	m.set_shader_parameter("albedo_color", clean_col)
	m.set_shader_parameter("rim_color", clean_col.lightened(0.32))
	m.set_shader_parameter("material_surface_type", HERO_COLOR_SCRIPT.SURFACE_CLOTH)
	m.set_shader_parameter("specular_strength", 0.05)
	m.set_shader_parameter("rim_strength", 0.14)
	_apply_cloth_ao_to_mat(m)
	m.next_pass = _get_cached_outline_mat(HERO_COLOR_SCRIPT.pick_outline_ink_for_color(clean_col, HERO_COLOR_SCRIPT.SURFACE_CLOTH), 0.016, clean_col)
	_rig_static_mat_cache[key] = m
	return m

func _build_sculpted_fist(elbow_piv: Node3D, is_right: bool) -> void:
	var side_in: float = -1.0 if is_right else 1.0
	var fist_root := Node3D.new()
	fist_root.name = "RightFist" if is_right else "LeftFist"
	fist_root.position = Vector3(0.0, -0.265, 0.015)
	elbow_piv.add_child(fist_root)

	var palm := _add_box(fist_root, Vector3(0.096, 0.086, 0.068), Vector3(0.0, 0.008, 0.0), _glove_mat)
	palm.rotation_degrees = Vector3(6.0, 0.0, 0.0)
	_add_box(fist_root, Vector3(0.100, 0.024, 0.024), Vector3(0.0, -0.024, 0.032), _inner_mat)
	for fi in 4:
		var fx: float = (float(fi) - 1.5) * 0.024
		var f_len: float = 0.058 if (fi == 1 or fi == 2) else 0.050
		var finger := _add_capsule(fist_root, 0.0135, f_len, Vector3(fx, -0.044, 0.014), _skin_mat)
		finger.rotation_degrees = Vector3(72.0, 0.0, 0.0)
		_add_sphere(fist_root, 0.014, Vector3(fx, -0.026, 0.038), _glove_mat)
	var thumb_base := _add_capsule(fist_root, 0.016, 0.056, Vector3(side_in * 0.050, -0.008, 0.022), _glove_mat)
	thumb_base.rotation_degrees = Vector3(38.0, 0.0, -side_in * 34.0)
	var thumb_tip := _add_capsule(fist_root, 0.0145, 0.054, Vector3(side_in * 0.026, -0.040, 0.042), _skin_mat)
	thumb_tip.rotation_degrees = Vector3(12.0, 0.0, side_in * 78.0)

func _add_box(parent: Node3D, sz: Vector3, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var key := "rb:%.4f:%.4f:%.4f" % [sz.x, sz.y, sz.z]
	var bm: BoxMesh = _rig_prim_cache.get(key, null)
	if bm == null:
		bm = BoxMesh.new()
		bm.size = sz
		_rig_prim_cache[key] = bm
	var mi := MeshInstance3D.new()
	mi.mesh = bm
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.material_override = mat
	parent.add_child(mi)
	return mi

func _add_sphere(parent: Node3D, rad: float, pos: Vector3, mat: Material) -> MeshInstance3D:
	var key := "rs:%.4f" % rad
	var sm: SphereMesh = _rig_prim_cache.get(key, null)
	if sm == null:
		sm = SphereMesh.new()
		sm.radius = rad
		sm.height = rad * 2.0
		sm.radial_segments = 12
		sm.rings = 6
		_rig_prim_cache[key] = sm
	var mi := MeshInstance3D.new()
	mi.mesh = sm
	mi.position = pos
	mi.material_override = mat
	parent.add_child(mi)
	return mi

func _add_capsule(parent: Node3D, rad: float, height: float, pos: Vector3, mat: Material) -> MeshInstance3D:
	var key := "rc:%.4f:%.4f" % [rad, height]
	var cm: CapsuleMesh = _rig_prim_cache.get(key, null)
	if cm == null:
		cm = CapsuleMesh.new()
		cm.radius = rad
		cm.height = height
		cm.radial_segments = 10
		cm.rings = 4
		_rig_prim_cache[key] = cm
	var mi := MeshInstance3D.new()
	mi.mesh = cm
	mi.position = pos
	mi.material_override = mat
	parent.add_child(mi)
	return mi

func _add_taper_cyl(parent: Node3D, top_r: float, bot_r: float, height: float, pos: Vector3, mat: Material) -> MeshInstance3D:
	var key := "ry:%.4f:%.4f:%.4f" % [top_r, bot_r, height]
	var cm: CylinderMesh = _rig_prim_cache.get(key, null)
	if cm == null:
		cm = CylinderMesh.new()
		cm.top_radius = top_r
		cm.bottom_radius = bot_r
		cm.height = height
		cm.radial_segments = 10
		_rig_prim_cache[key] = cm
	var mi := MeshInstance3D.new()
	mi.mesh = cm
	mi.position = pos
	mi.material_override = mat
	parent.add_child(mi)
	return mi

# ==============================================================================
# MODULAR CUSTOM FIGHTER LAB RIGGING (Barebones + Body Presets + Parts)
# ==============================================================================

func is_custom_modular_active() -> bool:
	return _custom_modular_active

func get_custom_weapon_archetype() -> String:
	return _custom_weapon_archetype

func _clear_custom_modular_rig_state() -> void:
	_custom_modular_active = false
	_custom_modular_cfg = {}
	_custom_body_vec = Vector3.ONE
	_custom_wants_hair = true
	_custom_weapon_archetype = "fist"
	_built_ornament_style_id = -999
	if _glb_root != null:
		_glb_root.scale = Vector3.ONE
	if _skeleton != null:
		for b_idx in _custom_bone_scales.keys():
			var bi := int(b_idx)
			if bi >= 0 and bi < _skeleton.get_bone_count():
				_skeleton.set_bone_pose_scale(bi, Vector3.ONE)
	_custom_bone_scales.clear()
	for f_sock: Node3D in [left_foot_attach, right_foot_attach]:
		if f_sock != null:
			for ch in f_sock.get_children():
				f_sock.remove_child(ch)
				ch.queue_free()

func _detach_pooled_accessory_nodes(sockets: Dictionary) -> void:
	if _active_acc_key != "" and _accessory_pool.has(_active_acc_key):
		var prev_entry: Dictionary = _accessory_pool[_active_acc_key]
		var prev_s: Dictionary = prev_entry.get("sockets", {})
		for sname in prev_s.keys():
			var sock: Node3D = sockets.get(sname, null)
			if sock == null:
				continue
			for pnode in prev_s[sname]:
				if is_instance_valid(pnode) and (pnode as Node).get_parent() == sock:
					sock.remove_child(pnode as Node)
		_active_acc_key = ""

func _clear_socket_children_except(sock: Node3D, keep_node: Node = null) -> void:
	if sock == null:
		return
	for ch in sock.get_children():
		if ch != keep_node:
			sock.remove_child(ch)
			ch.queue_free()

func _apply_custom_proportions_to_skeleton() -> void:
	if _modular_v3_active and _modular_assembler != null:
		_modular_assembler.reapply_active_body_preset_scales()
		return
	if _glb_root != null:
		_glb_root.scale = _custom_body_vec
	if _skeleton != null and not _custom_bone_scales.is_empty():
		var b_cnt := _skeleton.get_bone_count()
		for b_idx_v in _custom_bone_scales.keys():
			var bi := int(b_idx_v)
			if bi >= 0 and bi < b_cnt:
				_skeleton.set_bone_pose_scale(bi, _custom_bone_scales[b_idx_v] as Vector3)

func _register_custom_bone_scale(bone_names: PackedStringArray, scl: Vector3) -> void:
	if _skeleton == null:
		return
	for bn in bone_names:
		var bi := _skeleton.find_bone(bn)
		if bi >= 0:
			_custom_bone_scales[bi] = scl

func _configure_custom_body_proportions(body_type: String) -> void:
	if _skeleton != null:
		for b_idx_v in _custom_bone_scales.keys():
			var bi := int(b_idx_v)
			if bi >= 0 and bi < _skeleton.get_bone_count():
				_skeleton.set_bone_pose_scale(bi, Vector3.ONE)
	_custom_bone_scales.clear()
	var b_presets := CUSTOM_LAB.get_body_presets()
	var b_cfg: Dictionary = b_presets.get(body_type, b_presets["standard"])
	_custom_body_vec = b_cfg.get("rig_scale", Vector3.ONE) as Vector3
	match body_type:
		"slim":
			_register_custom_bone_scale(PackedStringArray(["DEF-spine.002", "DEF-spine.003"]), Vector3(0.95, 1.0, 0.95))
			_register_custom_bone_scale(PackedStringArray(["DEF-upper_arm.L", "DEF-upper_arm.R"]), Vector3(0.95, 1.0, 0.95))
			_register_custom_bone_scale(PackedStringArray(["DEF-thigh.L", "DEF-thigh.R"]), Vector3(0.92, 1.0, 0.92))
			_register_custom_bone_scale(PackedStringArray(["DEF-head"]), Vector3(1.06, 0.98, 1.06))
		"tall":
			_register_custom_bone_scale(PackedStringArray(["DEF-upper_arm.L", "DEF-upper_arm.R"]), Vector3(0.98, 1.05, 0.98))
			_register_custom_bone_scale(PackedStringArray(["DEF-forearm.L", "DEF-forearm.R"]), Vector3(0.96, 1.06, 0.96))
			_register_custom_bone_scale(PackedStringArray(["DEF-thigh.L", "DEF-thigh.R"]), Vector3(0.96, 1.04, 0.96))
			_register_custom_bone_scale(PackedStringArray(["DEF-head"]), Vector3(1.04, 0.88, 1.04))
		"heavy":
			_register_custom_bone_scale(PackedStringArray(["DEF-spine.002"]), Vector3(1.08, 1.0, 1.06))
			_register_custom_bone_scale(PackedStringArray(["DEF-spine.003"]), Vector3(1.12, 1.01, 1.08))
			_register_custom_bone_scale(PackedStringArray(["DEF-upper_arm.L", "DEF-upper_arm.R"]), Vector3(1.10, 1.0, 1.10))
			_register_custom_bone_scale(PackedStringArray(["DEF-forearm.L", "DEF-forearm.R"]), Vector3(1.08, 1.0, 1.08))
			_register_custom_bone_scale(PackedStringArray(["DEF-thigh.L", "DEF-thigh.R"]), Vector3(1.10, 1.0, 1.10))
			_register_custom_bone_scale(PackedStringArray(["DEF-head"]), Vector3(0.80, 0.96, 0.84))
		_:
			pass
	_apply_custom_proportions_to_skeleton()

func apply_modular_custom_config(cfg: Dictionary, held_item_visual: Node3D = null) -> void:
	build()
	if cfg.is_empty() or not bool(cfg.get("enabled", true)):
		_clear_custom_modular_rig_state()
		if not _saved_style_cfg.is_empty():
			apply_style_visuals(_saved_style_id, _saved_style_cfg)
		if _active_acc_id >= 0:
			apply_accessory_visuals(_active_acc_id, Color.WHITE, held_item_visual)
		return

	var clean := CUSTOM_LAB.validate_and_sanitize_config(cfg)
	if _modular_v3_active:
		_restore_base_glb_rig_from_modular_v3()
	_body_morph_id = ""
	_body_weapon_id = BODY_MORPH.WEAPON_BARE
	_custom_modular_active = true
	_custom_modular_cfg = clean.duplicate(true)
	_active_acc_id = -1
	_built_ornament_style_id = -999
	if _choreographer != null:
		_choreographer.stance_profile = ""

	var sockets: Dictionary = {
		"left_hand": left_hand_attach,
		"right_hand": right_hand_attach,
		"head": accessory_head_attach,
		"back": accessory_back_attach,
		"torso": accessory_torso_attach,
	}
	_detach_pooled_accessory_nodes(sockets)
	for sname in sockets.keys():
		_clear_socket_children_except(sockets[sname] as Node3D, held_item_visual)
	_clear_socket_children_except(style_ornament_root)
	_clear_socket_children_except(left_foot_attach)
	_clear_socket_children_except(right_foot_attach)

	var body_type := str(clean["body_type"])
	var face_id := str(clean["face_id"])
	var head_id := str(clean["head_id"])
	var top_id := str(clean["top_id"])
	var bottom_id := str(clean["bottom_id"])
	var weapon_id := str(clean["weapon_id"])
	_custom_weapon_archetype = CUSTOM_LAB.get_weapon_archetype(clean)

	# 1) Body Proportions
	_configure_custom_body_proportions(body_type)

	# 2) Face Texture + Optional 3D Sport Sunglasses Frame
	var face_presets := CUSTOM_LAB.get_face_presets()
	var face_tex_path := str((face_presets.get(face_id, face_presets["basic"]) as Dictionary)["tex_path"])
	if _face_patch_mesh_inst != null:
		_cur_face_expr = "neutral"
		_custom_neutral_face_path = face_tex_path
		_face_patch_mesh_inst.visible = not _is_vroid_or_external_mesh
		_face_patch_mesh_inst.material_override = RIG_BUILDER.get_cached_face_mat(face_tex_path)
	if face_id == "goggles" and accessory_head_attach != null:
		_build_custom_3d_goggles_accent(accessory_head_attach)

	# 3) Clothing Region Palette (Top + Bottom)
	_apply_custom_clothing_palette_and_meshes(top_id, bottom_id)

	# 4) Head / Hat Modular Parts
	_build_custom_head_parts(head_id)

	# 5) Weapons (Barehand / Wooden Sword / Steel Staff / Power Gauntlet)
	_build_custom_weapon_parts(weapon_id)

	# 6) Harmonize all modular part materials via HeroColorScript Look-Dev, recompute weapon tip reach & sync bone attachments
	var custom_pal := HERO_COLOR_SCRIPT.get_custom_fighter_palette(top_id, bottom_id, head_id)
	_cached_weapon_tip_z = _collect_max_local_z(right_hand_attach, Transform3D.IDENTITY) if right_hand_attach != null else 0.24
	_cached_left_weapon_tip_z = _collect_max_local_z(left_hand_attach, Transform3D.IDENTITY) if left_hand_attach != null else 0.24
	for sock_n: Node3D in [style_ornament_root, accessory_head_attach, accessory_back_attach, accessory_torso_attach, left_hand_attach, right_hand_attach, left_foot_attach, right_foot_attach]:
		if sock_n != null:
			_apply_lookdev_to_subtree(sock_n, custom_pal, held_item_visual, sock_n.name)
			_disable_shadows_recursive(sock_n)
	_sync_bone_attachments()

func _apply_custom_clothing_palette_and_meshes(top_id: String, bottom_id: String) -> void:
	var head_id := str(_custom_modular_cfg.get("head_id", "none"))
	var pal := HERO_COLOR_SCRIPT.get_custom_fighter_palette(top_id, bottom_id, head_id)
	_apply_palette_to_rig_mats(pal)
	var skin_col := pal.get("skin", Color(0.93, 0.74, 0.60)) as Color

	# 3D Torso costume props
	if accessory_torso_attach != null:
		_clear_socket_children_except(accessory_torso_attach)
		if top_id == "red_vest":
			var vest_root := Node3D.new()
			vest_root.name = "CustomRedVest"
			accessory_torso_attach.add_child(vest_root)
			var red_m := RIG_BUILDER.make_toon_mat(Color(0.84, 0.14, 0.16), Color(1.0, 0.48, 0.36), 0.32, 0.013)
			var skin_m := RIG_BUILDER.make_toon_mat(skin_col, Color(0.95, 0.72, 0.58), 0.12, 0.0)
			var gold_m := RIG_BUILDER.make_metal_mat(Color(0.96, 0.78, 0.20), 0.85, 0.22, Color(-1.0, 0.0, 0.0), 0.0, 0.008)
			var sash_m := RIG_BUILDER.make_toon_mat(Color(0.94, 0.74, 0.14), Color(1.0, 0.92, 0.48), 0.28, 0.012)
			# Bare chest sternum strip showing open vest cleanly without boxy slabs
			_add_box(vest_root, Vector3(0.072, 0.33, 0.022), Vector3(0.0, 0.24, 0.126), skin_m)
			for side in [-1.0, 1.0]:
				_add_box(vest_root, Vector3(0.044, 0.33, 0.024), Vector3(side * 0.056, 0.24, 0.126), red_m, Vector3(0.0, 0.0, -side * 6.0))
				_add_sphere(vest_root, 0.014, Vector3(side * 0.054, 0.17 + (0.06 if side > 0.0 else 0.0), 0.142), gold_m)
			RIG_BUILDER.add_mesh(vest_root, RIG_BUILDER.build_band_ring(0.170, 0.163, 0.056, 0.011, 20), sash_m, Vector3(0.0, 0.032, 0.0))
		elif top_id == "martial_gi":
			var gi_root := Node3D.new()
			gi_root.name = "CustomMartialGi"
			accessory_torso_attach.add_child(gi_root)
			var gi_m := RIG_BUILDER.make_toon_mat(Color(0.86, 0.85, 0.80), Color(0.76, 0.78, 0.84), 0.24, 0.012)
			var obi_m := RIG_BUILDER.make_toon_mat(Color(0.11, 0.12, 0.16), Color(0.32, 0.34, 0.44), 0.26, 0.012)
			var gold_m := RIG_BUILDER.make_metal_mat(Color(0.92, 0.74, 0.22), 0.85, 0.22, Color(-1.0, 0.0, 0.0), 0.0, 0.008)
			for side in [-1.0, 1.0]:
				_add_box(gi_root, Vector3(0.038, 0.31, 0.022), Vector3(side * 0.036, 0.27, 0.128), gi_m, Vector3(0.0, 0.0, side * 14.0))
			RIG_BUILDER.add_mesh(gi_root, RIG_BUILDER.build_band_ring(0.172, 0.164, 0.052, 0.012, 20), obi_m, Vector3(0.0, 0.032, 0.0))
			_add_box(gi_root, Vector3(0.042, 0.042, 0.024), Vector3(0.0, 0.032, 0.172), obi_m)
			for side in [-1.0, 1.0]:
				var tail_pts := PackedVector3Array([
					Vector3(side * 0.014, 0.018, 0.172),
					Vector3(side * 0.044, -0.072, 0.186),
					Vector3(side * 0.062, -0.165, 0.194),
				])
				RIG_BUILDER.add_mesh(gi_root, RIG_BUILDER.build_lofted_tube(tail_pts, PackedFloat32Array([0.020, 0.022, 0.016]), 6, true, true, Vector2(1.4, 0.45)), obi_m)
			_add_box(gi_root, Vector3(0.020, 0.042, 0.008), Vector3(0.052, -0.132, 0.194), gold_m)
		elif top_id == "street_jacket":
			var jk_root := Node3D.new()
			jk_root.name = "CustomStreetJacket"
			accessory_torso_attach.add_child(jk_root)
			var jk_m := RIG_BUILDER.make_toon_mat(Color(0.13, 0.18, 0.30), Color(0.28, 0.84, 1.0), 0.32, 0.014)
			var cyan_m := RIG_BUILDER.make_metal_mat(Color(0.22, 0.82, 0.98), 0.72, 0.24, Color(0.18, 0.76, 0.96), 0.45, 0.008)
			# High collar + zipper + fitted utility belt
			RIG_BUILDER.add_mesh(jk_root, RIG_BUILDER.build_band_ring(0.155, 0.140, 0.082, 0.014, 18), jk_m, Vector3(0.0, 0.432, -0.005))
			_add_box(jk_root, Vector3(0.018, 0.35, 0.014), Vector3(0.0, 0.24, 0.146), cyan_m)
			RIG_BUILDER.add_mesh(jk_root, RIG_BUILDER.build_band_ring(0.170, 0.163, 0.044, 0.010, 20), cyan_m, Vector3(0.0, 0.035, 0.0))

	# 3D Foot / Lower-leg props (DEF-foot space: +Y toward toes, +Z toward floor, -Y toward heel/ankle)
	for f_idx in 2:
		var foot_sock: Node3D = left_foot_attach if f_idx == 0 else right_foot_attach
		if foot_sock == null:
			continue
		_clear_socket_children_except(foot_sock)
		if bottom_id == "denim_sandals":
			var snd_m := RIG_BUILDER.make_toon_mat(Color(0.62, 0.40, 0.20), Color(0.86, 0.66, 0.40), 0.25, 0.012)
			var strap_m := RIG_BUILDER.make_toon_mat(Color(0.45, 0.28, 0.14), Color(0.75, 0.54, 0.32), 0.22, 0.010)
			_add_box(foot_sock, Vector3(0.105, 0.235, 0.026), Vector3(0.0, 0.010, 0.062), snd_m)
			_add_box(foot_sock, Vector3(0.112, 0.036, 0.068), Vector3(0.0, 0.045, 0.022), strap_m)
		elif bottom_id == "gi_pants":
			var tabi_m := RIG_BUILDER.make_toon_mat(Color(0.12, 0.14, 0.20), Color(0.32, 0.36, 0.48), 0.24, 0.010)
			var strap_gi := RIG_BUILDER.make_toon_mat(Color(0.84, 0.83, 0.79), Color(0.72, 0.74, 0.80), 0.24, 0.010)
			# Fitted martial tabi sole & ankle wrap snug around shin (no protruding hoop)
			_add_box(foot_sock, Vector3(0.106, 0.238, 0.028), Vector3(0.0, 0.012, 0.060), tabi_m)
			_add_box(foot_sock, Vector3(0.104, 0.034, 0.064), Vector3(0.0, 0.048, 0.020), strap_gi)
			_add_box(foot_sock, Vector3(0.098, 0.055, 0.056), Vector3(0.0, -0.065, -0.025), strap_gi)
		elif bottom_id == "combat_boots":
			var boot_m := RIG_BUILDER.make_toon_mat(Color(0.09, 0.10, 0.14), Color(0.32, 0.38, 0.52), 0.30, 0.012)
			var steel_m := RIG_BUILDER.make_metal_mat(Color(0.62, 0.68, 0.78), 0.85, 0.22, Color(-1.0, 0.0, 0.0), 0.0, 0.008)
			_add_box(foot_sock, Vector3(0.112, 0.245, 0.044), Vector3(0.0, 0.014, 0.056), boot_m)
			_add_box(foot_sock, Vector3(0.106, 0.072, 0.062), Vector3(0.0, 0.088, 0.030), steel_m)
			_add_box(foot_sock, Vector3(0.102, 0.066, 0.068), Vector3(0.0, -0.075, -0.018), boot_m)
			_add_box(foot_sock, Vector3(0.086, 0.026, 0.020), Vector3(0.0, -0.078, -0.055), steel_m)

func _build_custom_3d_goggles_accent(head_attach: Node3D) -> void:
	var gog := Node3D.new()
	gog.name = "CustomSportGoggles"
	# HeadBoneAttach -> AccessoryHeadAttach (y=-0.035, scale=0.52) -> eyes sit near local y=0.335, z=0.228
	gog.position = Vector3(0.0, 0.338, 0.222)
	head_attach.add_child(gog)
	var frame_m := RIG_BUILDER.make_metal_mat(Color(0.95, 0.74, 0.18), 0.88, 0.22, Color(-1.0, 0.0, 0.0), 0.0, 0.008)
	var lens_m := RIG_BUILDER.make_metal_mat(Color(0.10, 0.26, 0.44), 0.90, 0.14, Color(0.18, 0.62, 0.92), 0.45, 0.006)
	_add_box(gog, Vector3(0.048, 0.016, 0.022), Vector3(0.0, 0.014, 0.012), frame_m)
	for side in [-1.0, 1.0]:
		_add_box(gog, Vector3(0.105, 0.056, 0.020), Vector3(side * 0.084, 0.0, 0.006), frame_m, Vector3(0.0, side * 14.0, 0.0))
		_add_box(gog, Vector3(0.090, 0.042, 0.022), Vector3(side * 0.084, 0.0, 0.010), lens_m, Vector3(0.0, side * 14.0, 0.0))
		_add_box(gog, Vector3(0.018, 0.016, 0.195), Vector3(side * 0.148, 0.012, -0.090), frame_m)

func _build_custom_head_parts(head_id: String) -> void:
	var hair_m: ShaderMaterial = _hair_mat
	if hair_m == null:
		hair_m = RIG_BUILDER.make_toon_mat(Color(0.12, 0.12, 0.17), Color(0.48, 0.52, 0.72), 0.16, 0.014)
		hair_m.set_shader_parameter("material_surface_type", HERO_COLOR_SCRIPT.SURFACE_HAIR)
		hair_m.set_shader_parameter("specular_strength", 0.0)
		hair_m.set_shader_parameter("hair_angel_ring_strength", 0.54)

	match head_id:
		"none":
			_custom_wants_hair = false
			if style_ornament_root != null:
				style_ornament_root.visible = false
		"messy_hair":
			_custom_wants_hair = true
			if style_ornament_root != null:
				style_ornament_root.visible = not _is_vroid_or_external_mesh
				_build_custom_spiky_hair(style_ornament_root, hair_m, true)
		"straw_hat":
			_custom_wants_hair = true
			if style_ornament_root != null:
				style_ornament_root.visible = not _is_vroid_or_external_mesh
				_build_custom_spiky_hair(style_ornament_root, hair_m, false)
			if accessory_head_attach != null:
				var hat_root := Node3D.new()
				hat_root.name = "CustomStrawHat"
				hat_root.position = Vector3(0.0, 0.415, -0.018)
				hat_root.rotation_degrees = Vector3(-11.0, 0.0, 0.0)
				accessory_head_attach.add_child(hat_root)
				var hat_glb := RIG_BUILDER.instantiate_weapon_glb("res://assets/models/weapons/straw_hat_hero.glb", false)
				if hat_glb != null:
					hat_glb.scale = Vector3.ONE * 1.98
					hat_root.add_child(hat_glb)
				else:
					var straw_m := RIG_BUILDER.make_toon_mat(Color(0.95, 0.78, 0.28), Color(1.0, 0.94, 0.64), 0.34, 0.015)
					var band_m := RIG_BUILDER.make_toon_mat(Color(0.86, 0.14, 0.16), Color(1.0, 0.48, 0.42), 0.34, 0.014)
					RIG_BUILDER.add_cyl(hat_root, 0.32, 0.62, 0.032, Vector3.ZERO, straw_m, Vector3.ZERO, 22)
					RIG_BUILDER.add_sphere(hat_root, 0.32, Vector3(0.0, 0.04, 0.0), straw_m)
					RIG_BUILDER.add_mesh(hat_root, RIG_BUILDER.build_band_ring(0.325, 0.312, 0.084, 0.018, 22), band_m, Vector3(0.0, 0.048, 0.0))
		"red_bandana":
			_custom_wants_hair = true
			if style_ornament_root != null:
				style_ornament_root.visible = not _is_vroid_or_external_mesh
				_build_custom_spiky_hair(style_ornament_root, hair_m, true)
			if accessory_head_attach != null:
				var ban_root := Node3D.new()
				ban_root.name = "CustomRedBandana"
				accessory_head_attach.add_child(ban_root)
				var ban_m := RIG_BUILDER.make_toon_mat(Color(0.88, 0.12, 0.16), Color(1.0, 0.50, 0.42), 0.36, 0.014)
				RIG_BUILDER.add_mesh(ban_root, RIG_BUILDER.build_band_ring(0.205, 0.198, 0.056, 0.015, 24), ban_m, Vector3(0.0, 0.415, -0.008), Vector3(-8.0, 0.0, 0.0), Vector3(0.94, 1.0, 1.13))
				RIG_BUILDER.add_sphere(ban_root, 0.038, Vector3(0.0, 0.418, -0.238), ban_m)
				for side in [-1.0, 1.0]:
					var t_pts := PackedVector3Array([
						Vector3(side * 0.014, 0.412, -0.242),
						Vector3(side * 0.078, 0.376, -0.352),
						Vector3(side * 0.140, 0.310, -0.468),
						Vector3(side * 0.190, 0.240, -0.575),
					])
					RIG_BUILDER.add_mesh(ban_root, RIG_BUILDER.build_lofted_tube(t_pts, PackedFloat32Array([0.026, 0.036, 0.028, 0.008]), 8, true, true, Vector2(1.4, 0.42)), ban_m)
		"ninja_hood":
			_custom_wants_hair = false
			if style_ornament_root != null:
				style_ornament_root.visible = false
			if accessory_head_attach != null:
				var hood_root := Node3D.new()
				hood_root.name = "CustomNinjaHood"
				accessory_head_attach.add_child(hood_root)
				var hood_m := RIG_BUILDER.make_toon_mat(Color(0.11, 0.12, 0.18), Color(0.32, 0.40, 0.62), 0.32, 0.015)
				var trim_m := RIG_BUILDER.make_metal_mat(Color(0.74, 0.78, 0.88), 0.88, 0.20, Color(-1.0, 0.0, 0.0), 0.0, 0.010)
				var cloth_eye_m := RIG_BUILDER.make_toon_mat(Color(0.14, 0.16, 0.24), Color(0.38, 0.46, 0.68), 0.28, 0.012)
				# Skull cowl pulled slightly back (-Z) so sharp eye strip + forehead plate remain fully visible
				var h_dome := RIG_BUILDER.add_sphere(hood_root, 0.226, Vector3(0.0, 0.365, -0.058), hood_m)
				h_dome.scale = Vector3(1.00, 1.06, 0.98)
				var crown_c := RIG_BUILDER.add_sphere(hood_root, 0.198, Vector3(0.0, 0.470, -0.052), hood_m)
				crown_c.scale = Vector3(1.00, 0.76, 1.02)
				# Lower chin/jaw ninja mask leaving eye slit clear
				RIG_BUILDER.add_mesh(hood_root, RIG_BUILDER.build_band_ring(0.196, 0.184, 0.120, 0.016, 22), cloth_eye_m, Vector3(0.0, 0.192, -0.012), Vector3(6.0, 0.0, 0.0), Vector3(0.94, 1.0, 1.08))
				# Forehead headband + steel plate right above eyebrows
				RIG_BUILDER.add_mesh(hood_root, RIG_BUILDER.build_band_ring(0.208, 0.198, 0.054, 0.014, 22), cloth_eye_m, Vector3(0.0, 0.412, -0.012), Vector3(-6.0, 0.0, 0.0), Vector3(0.96, 1.0, 1.12))
				_add_box(hood_root, Vector3(0.165, 0.048, 0.018), Vector3(0.0, 0.418, 0.228), trim_m, Vector3(-6.0, 0.0, 0.0))
				# Draped hood tail
				for side in [-1.0, 1.0]:
					var n_pts := PackedVector3Array([
						Vector3(side * 0.012, 0.380, -0.245),
						Vector3(side * 0.058, 0.320, -0.345),
						Vector3(side * 0.095, 0.230, -0.420),
					])
					RIG_BUILDER.add_mesh(hood_root, RIG_BUILDER.build_lofted_tube(n_pts, PackedFloat32Array([0.022, 0.030, 0.010]), 7, true, true, Vector2(1.3, 0.42)), cloth_eye_m)

func _build_custom_spiky_hair(orn_root: Node3D, hair_m: ShaderMaterial, full_crown: bool) -> void:
	if full_crown:
		var cap := RIG_BUILDER.add_sphere(orn_root, 0.226, Vector3(0.0, 0.324, -0.030), hair_m)
		cap.scale = Vector3(0.98, 0.92, 1.07)
		var top_sp := RIG_BUILDER.add_sphere(orn_root, 0.180, Vector3(0.0, 0.405, -0.052), hair_m)
		top_sp.scale = Vector3(1.04, 0.66, 1.08)
		for sp_def in [
			[Vector3(0.0, 0.460, -0.020), Vector3(-18.0, 0.0, 0.0), 0.145, 0.048],
			[Vector3(-0.115, 0.420, -0.060), Vector3(-28.0, -24.0, 32.0), 0.155, 0.045],
			[Vector3(0.115, 0.420, -0.060), Vector3(-28.0, 24.0, -32.0), 0.155, 0.045],
			[Vector3(0.0, 0.385, -0.185), Vector3(-62.0, 0.0, 0.0), 0.175, 0.050],
		]:
			var h_spike := RIG_BUILDER.build_curved_horn(float(sp_def[2]), float(sp_def[3]), 0.006, 0.0, -0.04, 6, 8)
			RIG_BUILDER.add_mesh(orn_root, h_spike, hair_m, sp_def[0] as Vector3, sp_def[1] as Vector3)

	# Forehead bangs & side locks framing face cleanly without covering eyes
	for b_def in [
		[Vector3(-0.122, 0.394, 0.142), Vector3(108.0, -14.0, -30.0), 0.105, 0.032],
		[Vector3(-0.055, 0.410, 0.162), Vector3(106.0, -6.0, -14.0), 0.108, 0.034],
		[Vector3(0.012, 0.415, 0.166), Vector3(104.0, 4.0, 8.0), 0.102, 0.032],
		[Vector3(0.082, 0.408, 0.158), Vector3(106.0, 10.0, 20.0), 0.108, 0.034],
		[Vector3(0.132, 0.390, 0.136), Vector3(108.0, 16.0, 32.0), 0.102, 0.030],
	]:
		var bm := RIG_BUILDER.build_curved_horn(float(b_def[2]), float(b_def[3]), 0.005, 0.0, 0.01, 5, 7)
		RIG_BUILDER.add_mesh(orn_root, bm, hair_m, b_def[0] as Vector3, b_def[1] as Vector3)
	for side in [-1.0, 1.0]:
		var sb := RIG_BUILDER.build_curved_horn(0.145, 0.032, 0.006, side * 0.02, 0.02, 6, 7)
		RIG_BUILDER.add_mesh(orn_root, sb, hair_m, Vector3(side * 0.175, 0.255, 0.075), Vector3(145.0, side * 12.0, side * 16.0))
		var nl := RIG_BUILDER.build_curved_horn(0.155, 0.038, 0.007, side * 0.02, -0.04, 6, 7)
		RIG_BUILDER.add_mesh(orn_root, nl, hair_m, Vector3(side * 0.085, 0.285, -0.185), Vector3(-130.0, side * 16.0, side * 12.0))

func _build_custom_weapon_parts(weapon_id: String) -> void:
	match weapon_id:
		"wooden_sword":
			if right_hand_attach != null:
				var bokken := Node3D.new()
				bokken.name = "CustomWoodenSword"
				bokken.rotation_degrees = Vector3(12.0, -14.0, 0.0)
				right_hand_attach.add_child(bokken)
				var wood_m := RIG_BUILDER.make_toon_mat(Color(0.76, 0.52, 0.26), Color(0.96, 0.78, 0.48), 0.26, 0.014)
				var grip_m := RIG_BUILDER.make_toon_mat(Color(0.16, 0.14, 0.18), Color(0.38, 0.36, 0.44), 0.22, 0.012)
				var guard_m := RIG_BUILDER.make_toon_mat(Color(0.28, 0.22, 0.18), Color(0.55, 0.46, 0.36), 0.24, 0.012)
				# Grip extending along Z inside fist, tsuba guard, curved wooden blade along +Z
				RIG_BUILDER.add_cyl(bokken, 0.022, 0.020, 0.34, Vector3(0.0, 0.0, -0.11), grip_m, Vector3(90.0, 0.0, 0.0), 10)
				RIG_BUILDER.add_cyl(bokken, 0.056, 0.056, 0.018, Vector3(0.0, 0.0, 0.065), guard_m, Vector3(90.0, 0.0, 0.0), 14)
				RIG_BUILDER.add_mesh(bokken, RIG_BUILDER.build_blade_mesh(1.18, 0.062, 0.024, 0.045, 10, false), wood_m, Vector3(0.0, 0.0, 0.075))
		"steel_staff":
			if right_hand_attach != null:
				var staff := Node3D.new()
				staff.name = "CustomSteelStaff"
				right_hand_attach.add_child(staff)
				var steel_m := RIG_BUILDER.make_metal_mat(Color(0.74, 0.80, 0.88), 0.88, 0.18, Color(-1.0, 0.0, 0.0), 0.0, 0.013)
				var brass_m := RIG_BUILDER.make_metal_mat(Color(0.92, 0.72, 0.22), 0.90, 0.20, Color(-1.0, 0.0, 0.0), 0.0, 0.010)
				var wrap_m := RIG_BUILDER.make_toon_mat(Color(0.18, 0.20, 0.28), Color(0.45, 0.52, 0.68), 0.26, 0.012)
				# Balanced long bo-staff centered slightly forward in right hand (+Z forward, -Z tail)
				RIG_BUILDER.add_cyl(staff, 0.024, 0.024, 1.72, Vector3(0.0, 0.0, 0.18), steel_m, Vector3(90.0, 0.0, 0.0), 14)
				RIG_BUILDER.add_cyl(staff, 0.028, 0.028, 0.28, Vector3(0.0, 0.0, 0.0), wrap_m, Vector3(90.0, 0.0, 0.0), 12)
				for cap_z in [-0.66, 1.02]:
					RIG_BUILDER.add_cyl(staff, 0.032, 0.032, 0.055, Vector3(0.0, 0.0, cap_z), brass_m, Vector3(90.0, 0.0, 0.0), 14)
					RIG_BUILDER.add_sphere(staff, 0.030, Vector3(0.0, 0.0, cap_z + (0.032 if cap_z > 0.0 else -0.032)), brass_m)
		"power_gauntlet":
			var armor_m := RIG_BUILDER.make_metal_mat(Color(0.24, 0.28, 0.36), 0.86, 0.20, Color(-1.0, 0.0, 0.0), 0.0, 0.014)
			var plate_m := RIG_BUILDER.make_toon_mat(Color(0.16, 0.48, 0.88), Color(0.48, 0.90, 1.0), 0.42, 0.014)
			var core_m := RIG_BUILDER.make_glow_mat(Color(0.26, 0.92, 1.0), 2.1, 0.95)
			for hand_sock: Node3D in [left_hand_attach, right_hand_attach]:
				if hand_sock == null:
					continue
				var g_root := Node3D.new()
				g_root.name = "CustomPowerGauntlet"
				hand_sock.add_child(g_root)
				_add_box(g_root, Vector3(0.124, 0.112, 0.105), Vector3(0.0, 0.008, 0.016), armor_m)
				_add_box(g_root, Vector3(0.104, 0.044, 0.032), Vector3(0.0, 0.042, 0.064), plate_m)
				RIG_BUILDER.add_cyl(g_root, 0.072, 0.064, 0.135, Vector3(0.0, -0.095, -0.014), armor_m, Vector3.ZERO, 14)
				RIG_BUILDER.add_sphere(g_root, 0.028, Vector3(0.0, 0.005, 0.074), core_m)
				for ki in 4:
					var kx: float = lerpf(-0.040, 0.040, float(ki) / 3.0)
					RIG_BUILDER.add_sphere(g_root, 0.018, Vector3(kx, 0.035, 0.064), core_m)

func _build_core_aura_awakening(root: Node3D, accent_col: Color) -> Dictionary:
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

func _configure_body_morph_proportions(body_id: String) -> void:
	if _skeleton != null:
		for b_idx_v in _custom_bone_scales.keys():
			var bi := int(b_idx_v)
			if bi >= 0 and bi < _skeleton.get_bone_count():
				_skeleton.set_bone_pose_scale(bi, Vector3.ONE)
	_custom_bone_scales.clear()
	match body_id:
		BODY_MORPH.BODY_AGILE:
			# Ultra-lean skinny agile silhouette (진짜 홀쭉이 날렵이!) — narrow 0.66x frame + crisp natural head!
			_custom_body_vec = Vector3(0.66, 1.05, 0.66)
			_register_custom_bone_scale(PackedStringArray(["DEF-head"]), Vector3(1.34, 0.96, 1.34))
			_register_custom_bone_scale(PackedStringArray(["DEF-hand.L", "DEF-hand.R"]), Vector3(1.20, 0.98, 1.20))
		BODY_MORPH.BODY_HEAVY:
			# Massive unmistakably fat powerhouse bruiser (진짜 좆돼지 뚱이!) — huge 1.44x frame + wide belly core + compact head!
			_custom_body_vec = Vector3(1.44, 1.06, 1.44)
			_register_custom_bone_scale(PackedStringArray(["DEF-spine.001"]), Vector3(1.22, 0.96, 1.28))
			_register_custom_bone_scale(PackedStringArray(["DEF-head"]), Vector3(0.60, 0.92, 0.60))
			_register_custom_bone_scale(PackedStringArray(["DEF-hand.L", "DEF-hand.R"]), Vector3(0.84, 0.92, 0.84))
		_:
			# Athletic V-taper UFC MMA Fighter (진짜 UFC 파이터 평범이!) — defined broad upper torso + clean head!
			_custom_body_vec = Vector3(1.02, 1.00, 1.00)
			_register_custom_bone_scale(PackedStringArray(["DEF-spine.002"]), Vector3(1.12, 1.02, 1.08))
			_register_custom_bone_scale(PackedStringArray(["DEF-head"]), Vector3(0.90, 0.98, 0.92))
	_apply_custom_proportions_to_skeleton()

func apply_body_morph_visuals(body_id: String, held_item_visual: Node3D = null, weapon_id: String = "bare_fist") -> void:
	build()
	if not BODY_MORPH.is_valid_body_id(body_id):
		return
	if _custom_modular_active:
		_clear_custom_modular_rig_state()
	var clean_w := weapon_id if BODY_MORPH.is_valid_weapon_id(weapon_id) else BODY_MORPH.WEAPON_BARE
	_body_morph_id = body_id
	_body_weapon_id = clean_w
	_custom_wants_hair = true
	_active_acc_id = int(BODY_MORPH.get_backing_accessory_id(body_id))
	_built_ornament_style_id = -999

	var valid_held: Node3D = held_item_visual if is_instance_valid(held_item_visual) else null
	var sockets: Dictionary = {
		"left_hand": left_hand_attach,
		"right_hand": right_hand_attach,
		"head": accessory_head_attach,
		"back": accessory_back_attach,
		"torso": accessory_torso_attach,
	}
	_detach_pooled_accessory_nodes(sockets)
	for sname in sockets.keys():
		_clear_socket_children_except(sockets[sname] as Node3D, valid_held)
	_clear_socket_children_except(style_ornament_root)
	_clear_socket_children_except(left_foot_attach)
	_clear_socket_children_except(right_foot_attach)

	var pal := BODY_MORPH.get_body_palette(body_id)
	_apply_palette_to_rig_mats(pal)

	# Phase 3 Mainline Body Swap (P1-01): ModularAvatarAssembler v3 replaces legacy base_fighter.glb
	if body_pivot != null:
		if not is_instance_valid(_modular_assembler) or _modular_assembler.get_parent() != body_pivot:
			_modular_assembler = MODULAR_ASSEMBLER.new()
			_modular_assembler.name = "ModularAvatarV3"
			body_pivot.add_child(_modular_assembler)
		# Park external BoneAttachment3D sockets onto _base_skeleton before gender swap frees old mannequin
		if _modular_v3_active and _base_skeleton != null and not _modular_assembler.can_reuse_for_body(body_id):
			_rebind_bone_attachments_to_skeleton(_base_skeleton, false)
		var asm_res: Dictionary = _modular_assembler.assemble_for_fighter_rig(body_id, pal)
		if bool(asm_res.get("ok", false)):
			var mod_skel: Skeleton3D = _modular_assembler.get_skeleton()
			var mod_ap: AnimationPlayer = _modular_assembler.get_animation_player()
			var skel_changed: bool = (not _modular_v3_active or _skeleton != mod_skel or (_head_bone_attach != null and _head_bone_attach.get_parent() != mod_skel))
			_modular_v3_active = true
			_custom_bone_scales.clear()
			_custom_body_vec = Vector3.ONE
			if _glb_root != null:
				_glb_root.visible = false
				_glb_root.scale = Vector3.ONE
			if _face_patch_mesh_inst != null:
				_face_patch_mesh_inst.visible = false
			if style_ornament_root != null:
				style_ornament_root.visible = false
			_modular_assembler.visible = (not _awakening_hide_human and not _awakening_replace_human)
			_skeleton = mod_skel
			_anim_player = mod_ap
			_modular_toon_mats = _modular_assembler.get_active_toon_materials()
			if skel_changed:
				_rebind_bone_attachments_to_skeleton(_skeleton, true)
				_refresh_bound_skeleton_caches()
			if _choreographer != null:
				_choreographer.stance_profile = _resolve_active_stance_profile()
				_choreographer.body_morph_profile = _body_morph_id
			if _invincible_alpha_last < 0.999:
				set_invincible_alpha(_invincible_alpha_last)
			if _hit_flash_timer > 0.0:
				_apply_flash_state(true)

			# Mount shared 3D weapons cleanly on 5-finger hand sockets (bare_fist leaves 5 fingers 100% exposed!)
			if clean_w == BODY_MORPH.WEAPON_GLOVES:
				_build_body_shared_boxing_gloves(body_id)
			elif clean_w == BODY_MORPH.WEAPON_SWORD:
				_build_body_shared_blade_sword(body_id)

			_cached_weapon_tip_z = _collect_max_local_z(right_hand_attach, Transform3D.IDENTITY) if right_hand_attach != null else 0.24
			_cached_left_weapon_tip_z = _collect_max_local_z(left_hand_attach, Transform3D.IDENTITY) if left_hand_attach != null else 0.24
			for sock_v3: Node3D in [accessory_head_attach, accessory_back_attach, accessory_torso_attach, left_hand_attach, right_hand_attach, left_foot_attach, right_foot_attach]:
				if is_instance_valid(sock_v3):
					_apply_lookdev_to_subtree(sock_v3, pal, valid_held, sock_v3.name)
					_disable_shadows_recursive(sock_v3)
			_sync_bone_attachments()
			return

	# Fallback path ONLY if modular v3 GLBs are missing on disk
	if _choreographer != null:
		_choreographer.stance_profile = _resolve_active_stance_profile()
		_choreographer.body_morph_profile = _body_morph_id
	_configure_body_morph_proportions(body_id)

	var face_path := "res://assets/textures/char/custom_face_scar_sharp.png" if body_id == BODY_MORPH.BODY_AGILE else "res://assets/textures/char/custom_face_basic.png"
	if _face_patch_mesh_inst != null:
		_cur_face_expr = "neutral"
		_custom_neutral_face_path = face_path
		_face_patch_mesh_inst.visible = not _is_vroid_or_external_mesh
		_face_patch_mesh_inst.material_override = RIG_BUILDER.get_cached_face_mat(face_path)

	if style_ornament_root != null:
		style_ornament_root.visible = not _is_vroid_or_external_mesh
		var h_col: Color = pal.get("hair", Color(0.10, 0.11, 0.16)) as Color
		var hair_m := RIG_BUILDER.make_toon_mat(h_col, h_col.lightened(0.28), 0.16, 0.014)
		hair_m.set_shader_parameter("material_surface_type", HERO_COLOR_SCRIPT.SURFACE_HAIR)
		hair_m.set_shader_parameter("hair_angel_ring_strength", 0.34)
		_build_custom_spiky_hair(style_ornament_root, hair_m, true)

	if clean_w == BODY_MORPH.WEAPON_GLOVES:
		_build_body_shared_boxing_gloves(body_id)
	elif clean_w == BODY_MORPH.WEAPON_SWORD:
		_build_body_shared_blade_sword(body_id)

	_cached_weapon_tip_z = _collect_max_local_z(right_hand_attach, Transform3D.IDENTITY) if right_hand_attach != null else 0.24
	_cached_left_weapon_tip_z = _collect_max_local_z(left_hand_attach, Transform3D.IDENTITY) if left_hand_attach != null else 0.24
	for sock_n: Node3D in [style_ornament_root, accessory_head_attach, accessory_back_attach, accessory_torso_attach, left_hand_attach, right_hand_attach, left_foot_attach, right_foot_attach]:
		if sock_n != null:
			_apply_lookdev_to_subtree(sock_n, pal, held_item_visual, sock_n.name)
			_disable_shadows_recursive(sock_n)
	_sync_bone_attachments()


func _build_body_shared_boxing_gloves(body_id: String) -> void:
	# Iconic glossy-crimson padded boxing gloves with white lace wrist cuff — SAME shared weapon on all 3 bodies!
	var glove_red := RIG_BUILDER.make_toon_mat(Color(0.88, 0.10, 0.13), Color(1.0, 0.44, 0.36), 0.34, 0.016)
	var cuff_white := RIG_BUILDER.make_toon_mat(Color(0.96, 0.95, 0.92), Color(1.0, 1.0, 0.98), 0.18, 0.012)
	var accent_col := Color(0.24, 0.92, 1.0) if body_id == BODY_MORPH.BODY_AGILE else (Color(1.0, 0.66, 0.14) if body_id == BODY_MORPH.BODY_HEAVY else Color(0.98, 0.80, 0.22))
	var trim_m := RIG_BUILDER.make_metal_mat(accent_col, 0.88, 0.22, Color(-1.0, 0.0, 0.0), 0.0, 0.010)
	var g_scale_vec: Vector3
	if _modular_v3_active:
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


func _build_body_shared_blade_sword(body_id: String) -> void:
	# Exact same iconic steel saber/sword GLB wielded across all 3 bodies!
	var wrap_m := RIG_BUILDER.make_toon_mat(Color(0.14, 0.15, 0.20), Color(0.40, 0.45, 0.56), 0.20, 0.011)
	var accent_col := Color(0.24, 0.92, 1.0) if body_id == BODY_MORPH.BODY_AGILE else (Color(1.0, 0.62, 0.14) if body_id == BODY_MORPH.BODY_HEAVY else Color(0.98, 0.34, 0.24))
	var trim_m := RIG_BUILDER.make_metal_mat(accent_col, 0.88, 0.20, Color(-1.0, 0.0, 0.0), 0.0, 0.009)
	if not _modular_v3_active:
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
		if _modular_v3_active:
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
