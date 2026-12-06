class_name FighterBase
extends CharacterBody3D

signal stats_changed
signal ko_or_ringout(fighter: FighterBase, reason: String)
signal combo_updated(count: int, tag: String)
signal guard_crushed(fighter: FighterBase)
signal awakened_skill_triggered(fighter: FighterBase, slot: String, move_id: String, move_label: String)
signal emote_started(emote_id: String, is_victory: bool)
signal emote_cancelled()
signal hit_state_entered(hit_state: int, world_pos: Vector3, hit_normal: Vector3, meta: Dictionary)
signal ultimate_triggered(fighter: FighterBase, title: String, accent_col: Color, special_mode: String)

enum HitState {
	NONE = 0,
	STAGGER = 1,
	AIRBORNE_LAUNCH = 2,
	GROUND_BOUNCE = 3,
	DOWNED_OTG_PICKUP = 4,
	HARD_KNOCKDOWN = 5,
}

enum State {
	IDLE,
	MOVE,
	DASH,
	BRAKE,
	ATTACK,
	CHASE_DASH,
	THROW_WINDUP,
	THROW_RECOVERY,
	GUARD,
	STUNNED,
	DOWNED,
	CHARGING,
	GRAB_HOLD,
	DEAD,
	WAKEUP_ROLL,
	AIMING,
}

const BASE_SPEED := 4.65
const DASH_SPEED_MULT := 1.38
const ATTACK_TEMPO_SCALE := 1.48
const BODY_MORPH_TEMPO_SCALE := 1.38
const PROJ_SPEED_SCALE := 0.80
const HITSTOP_MAX_CAP := 0.24
const IPS_MAX_HITS := 5
const IPS_MAX_STUN_ACCUM := 2.1
const IPS_DAMAGE_PRORATION := [1.0, 0.88, 0.76, 0.65, 0.55, 0.45]
const BRAKE_DURATION := 0.18
const DASH_RELEASE_GRACE := 0.055
const DASH_TURN_LAG_TIME := 0.015
const GROUND_STOP_DECEL := 40.0
const GROUND_TURN_ACCEL := 48.0
const BASE_JUMP := 12.6
const GRAVITY := 35.0
const SOFT_LOCK_RADIUS := 5.0
const MICRO_LOCK_RADIUS := 3.2
const MICRO_LOCK_COS_LIMIT := 0.793353 # cos(37.5 deg) -> front 75-deg cone (±37.5 deg)
const PASSTHROUGH_LOCK_WINDOW := 0.45
const PASSTHROUGH_LOCK_RADIUS := 2.8
const THROW_LOCK_RADIUS := 12.0
const CHASE_STOP_DIST := 0.90
const INPUT_BUFFER_GENEROUS := 0.30
const BOUNCE_FOLLOWUP_CANCEL_DELAY := 0.12
const ITEM_PICKUP_RADIUS := 1.5
const GRAB_RADIUS := 2.15
const GRAB_HOLD_TIME := 0.24
const THROW_BRAKE_TIME := 0.15
const THROW_RECOVERY_TIME := 0.15
const INVINCIBLE_DURATION := 2.0
const WAKEUP_INVINCIBLE_DURATION := 0.75
const UKEMI_INVINCIBLE_DURATION := 0.65
const UKEMI_MP_BONUS := 5.0
const AIRBORNE_CHASE_GRACE := 0.35
const WAKEUP_ROLL_DURATION := 0.42
const WAKEUP_ROLL_SPEED := 9.5
const MAX_GUARD_HP := 100.0
const GUARD_DRAIN_PER_SEC := 18.0
const GUARD_REGEN_PER_SEC := 14.0
const GUARD_CRUSH_STUN := 1.5
const GUARD_COUNTER_WINDOW := 0.26
const GUARD_COUNTER_MP_COST := 12.0
const CHARGE_BREAK_TIME := 0.30
const CHARGE_MAX_TIME := 0.85
const DOWNED_DURATION := 1.58
const UKEMI_WINDOW := 0.42
const START_MP_RATIO := 0.0
const BODY_MORPH_START_MP_RATIO := 0.50
const PASSIVE_MP_REGEN := 0.0
const HIT_TAKEN_MP_GAIN := 3.5
const HIT_TAKEN_SUBHIT_MP_MULT := 0.35
const HIT_TAKEN_MAX_MP_PER_CAST := 5.5
const GUARD_TAKEN_MP_GAIN := 0.0
const ATTACK_HIT_MP_GAIN := 2.5
const STRONG_HIT_MP_GAIN := 3.0
const GUARD_PRESSURE_MP_GAIN := 1.5
const POST_EXT_ATTACK_MP_MULT := 0.50
const MP_NONCOMBAT_GRACE := 6.0
const MP_NONCOMBAT_DECAY_PER_SEC := 0.0

# 1323 Defender Agency, 3-Way Combo Scaling & 1-Extension Discipline Constants
const COMBO_DAMAGE_PRORATION := [1.00, 0.88, 0.76, 0.65, 0.55, 0.46, 0.38, 0.32, 0.27, 0.23, 0.20, 0.18]
const COMBO_MAX_DAMAGE_NO_MP := 28.0
const COMBO_MAX_DAMAGE_WITH_MP := 35.0
const COMBO_MAX_DAMAGE_WITH_ULT := 42.0
const VV_ESCAPE_TAP_WINDOW := 0.30
const COMBO_ESCAPE_MP_COST := 28.0
const COMBO_ESCAPE_COOLDOWN := 8.0
const COMBO_ESCAPE_MIN_HITS := 3
const COMBO_ESCAPE_AIR_IFRAMES := 0.46
const COMBO_ESCAPE_BOUND_IFRAMES := 0.42
const COMBO_ESCAPE_AIR_BACK_VX := 5.8
const COMBO_ESCAPE_AIR_VY := 6.2
const COMBO_ESCAPE_BOUND_PUSH_VX := 3.2
const BOUND_ESCAPE_WINDOW_SEC := 0.48
const MAX_COMBO_EXTENSIONS := 1
const COMBO_MAX_DURATION_SEC := 4.60
const AIR_C_ABSOLUTE_HARD_CAP := 5
const SCREW_SPIN_HORIZ_SPEED := 5.40
const SCREW_SLIDE_INIT_SPEED := 3.65
const SCREW_SLIDE_DECEL := 5.2
const SCREW_SLIDE_WINDOW_SEC := 0.88
const WALL_SPLAT_ELIGIBLE_MIN_SPEED := 7.2
const BOUND_COMPRESS_HOLD_SEC := 0.065
const GROUND_BOUNCE_GRAVITY_MULT := 0.75
const AIRBORNE_LAUNCH_GRACE_SEC := 0.30
const AIRBORNE_LAUNCH_GRAVITY_MULT := 0.78
const AIRBORNE_LAUNCH_VY_MIN := 10.2
const AIRBORNE_LAUNCH_VY_MAX := 11.2
const OTG_PICKUP_WINDOW_SEC := 0.70
const HEAVY_OTG_PICKUP_WINDOW_SEC := 1.08
const DASH_ATTACK_BRAKE_DECEL := 140.0
const HARD_KD_FLOOR_DURATION := 0.55
const HARD_KD_WAKEUP_DURATION := 0.65
const HIT_STATE_COLOR_STAGGER := Color(1.0, 0.94, 0.72)      # White-Gold
const HIT_STATE_COLOR_AIRBORNE := Color(0.141, 0.902, 1.0)   # #24E6FF Cyan
const HIT_STATE_COLOR_BOUNCE := Color(1.0, 0.627, 0.118)     # #FFA01E Amber-Gold
const HIT_STATE_COLOR_OTG := Color(0.180, 0.910, 0.612)      # #2EE89C Mint-Lime
const HIT_STATE_COLOR_HARD_KD := Color(0.78, 0.84, 0.92)     # Cool Silver
const JUST_FRAME_WINDOW := 0.085
const JUST_FRAME_BONUS_DAMAGE := 1.2
const JUST_FRAME_WINDUP_MULT := 0.80
const MAX_COMBO_DASH_CANCELS := 1
const FREEZE_MAX_DURATION := 1.15
const FREEZE_IMMUNITY_DURATION := 4.0
const FREEZE_SHATTER_MAX_HITS := 3
const FREEZE_MASH_REDUCTION := 0.16
const GUARD_REENTRY_MIN_HP := 15.0
const WALL_BOUNCE_MIN_SPEED := 11.5
const HITSTOP_GUARD := 0.036
const HITSTOP_LIGHT := 0.045
const HITSTOP_HEAVY := 0.088
const HITSTOP_FINISHER := 0.118
const HITSTOP_ULTIMATE := 0.145

var fighter_name: String = "Fighter"
var team_id: int = -1 # -1 = FFA/solo, 0 = Blue Team, 1 = Red Team
var training_infinite_mp: bool = false
var net_peer_id: int = 0
var net_client_puppet: bool = false
var _net_target_pos: Vector3 = Vector3.ZERO
var _net_target_facing: Vector3 = Vector3.FORWARD
var _net_has_snap: bool = false
var _net_atk_prog: float = 0.0
var _net_phase_prog: float = 0.0
var _net_atk_seq: int = 0
var _net_last_am: String = ""
var _puppet_swing_fx_done: bool = false
var _net_ignore_bw_timer: float = 0.0
var style_id: CharacterStyleData.StyleId = CharacterStyleData.StyleId.BRAWLER
var style_cfg: Dictionary = {}
var accessory_id: CharacterStyleData.AccessoryId = CharacterStyleData.AccessoryId.FLAME_GAUNTLET
var accessory_cfg: Dictionary = {}
static var _auto_name_set: Dictionary = {}

var max_hp: float = 100.0
const AWAKENING_DURATION := 14.0
const RIG_DISPATCHER := preload("res://scripts/rig/rig_dispatcher.gd")
const BLADE_TRAIL_SCRIPT := preload("res://scripts/vfx_blade_trail.gd")
const HIT_STATE_VFX_SCRIPT := preload("res://scripts/vfx_readability/hit_state_vfx_controller.gd")
const ACC_BASIC_MOVES := preload("res://scripts/rig/accessory_basic_moves.gd")
const BODY_MORPH := preload("res://scripts/body_morph_data.gd")
const JUNGWON_PROFILE := preload("res://scripts/jungwon_combo_profile.gd")
const MY_PAGE_STORE := preload("res://scripts/ui/mypage_loadout_store.gd")
const SKILL_REGISTRY := preload("res://scripts/skill_registry.gd")
const EMOTE_CATALOG := preload("res://scripts/emote_gacha_catalog.gd")
const EMOTE_ANIMATOR := preload("res://scripts/rig/emote_animator.gd")
const EMOTE_TAGLINE_FONT := preload("res://assets/fonts/NanumGothic-Regular.ttf")
const EMOTE_TAGLINE_Y_OFFSET := 2.465
const ENABLE_WAKEUP_CAPSULE_SHELL := false
const CLIFF_MELEE_MAX_DY := 0.65
const GLOBAL_KB_HORIZ_SCALE := 0.78
const GLOBAL_KB_VERT_SCALE := 0.86

var _hit_state_vfx_bound: bool = false
var _was_otg_ring_synced: bool = false
var mypage_skill_loadout: Dictionary = {}
var _ultimate_chase_target: FighterBase = null
var _ultimate_surge_active: bool = false
var body_morph_id: String = ""
var body_weapon_id: String = BODY_MORPH.WEAPON_BARE
var combat_profile: String = "" # "" = follow JungwonComboProfile.active_profile ("default" vs "jungwon_mp")
var skill_source_accessory_id: int = -1
var decoupled_skill_slots: Dictionary = {}

var hp: float = 100.0
var max_mp: float = 100.0
var mp: float = 0.0
var mp_noncombat_idle_sec: float = 0.0
var is_mp_decaying: bool = false
var max_guard_hp: float = MAX_GUARD_HP
var guard_hp: float = MAX_GUARD_HP
var stocks: int = 3

var awakening_gauge: float = 0.0
var max_awakening_gauge: float = 100.0
var is_awakened: bool = false
var awakening_stage: int = 0
var awakening_timer: float = 0.0
var _awakening_stage_lock: float = 0.0
var awakening_used_this_round: bool = false

var _victim_combo_hits: int = 0
var _victim_stun_accum: float = 0.0
var _victim_ips_kd_forced: bool = false
var _victim_combo_ext_used: bool = false
var _victim_combo_ext_kind: String = ""
var _victim_post_ext_hits: int = 0
var _victim_combo_damage_accum: float = 0.0
var _victim_combo_tier_cap: float = COMBO_MAX_DAMAGE_NO_MP
var _victim_combo_elapsed: float = 0.0
var _victim_juggle_active: bool = false
var _victim_cast_mp_gain_accum: float = 0.0
var _victim_jw_bounce_count: int = 0
var _bound_compress_timer: float = 0.0
var _bound_escape_window_timer: float = 0.0
var _recent_jump_timer: float = 0.0
var _wall_splat_stick_timer: float = 0.0
var _wall_splat_peel_dir: Vector3 = Vector3.ZERO
var _can_wall_splat_this_hit: bool = false
var _pending_screw_slide: bool = false
var _screw_slide_timer: float = 0.0
var _screw_slide_dir: Vector3 = Vector3.ZERO
var _vv_tap_timer: float = 0.0
var _vv_tap_armed: bool = false
var _combo_escape_cd: float = 0.0
var _hit_by_ultimate_lock: bool = false
var _escape_pose_timer: float = 0.0
var combo_escapes_used: int = 0

# Agile Air-Chain & Jungwon MP-Profile State
var _air_c_chain_step: int = 0
var _air_c_total_since_takeoff: int = 0
var _air_x_bridge_landed: bool = false
var _air_post_x_c_used: bool = false
var _air_rejump_used: bool = false
var _air_rejump_window_timer: float = 0.0
var _air_ext_phase: int = 0
var _last_hit_was_guarded: bool = false
var _jw_air_xc_landed: bool = false
var _jw_after_dx_timer: float = 0.0
var _jw_after_dc_pickup: bool = false
var _jw_after_dc_timer: float = 0.0
var _jw_cmd_grab_bounced_timer: float = 0.0
var _is_chain_finisher_attack: bool = false
var _queued_extra_c: bool = false
# Fast C,C,X: X pressed while the 2nd C still waits in the 1-slot buffer. Re-armed as a buffered X once that C starts.
var _queued_x_after_c: bool = false
var _last_c_step_elapsed: float = 99.0
var _c_neutral_elapsed: float = 99.0
var _line_pierce_hit_any: bool = false
var _state_stuck_timer: float = 0.0
var _last_watched_state: int = -1

var state: State = State.IDLE
var facing_dir: Vector3 = Vector3.FORWARD
var opponent: FighterBase = null
var projectiles_parent: Node = null
var vfx_parent: Node = null
var camera_rig: CameraRig = null

var is_dead_or_respawning: bool = false
var invincible_timer: float = 0.0
var wakeup_invincible_timer: float = 0.0
var freeze_timer: float = 0.0
var _is_guard_crushed: bool = false
var _hud_dirty: bool = false
var _hud_emit_accum: float = 0.0
var _was_invincible_vis: bool = false
var _airborne_chase_grace_timer: float = 0.0
var _wakeup_roll_timer: float = 0.0
var _wakeup_roll_dir: Vector3 = Vector3.ZERO

# Held field item
var held_item_type: int = -1 # -1 none, else FieldItem.ItemType
var held_item_durability: int = 0
var _throw_target: FighterBase = null

# Movement, Dash, Grab, Charge, Downed & Knockback
var knockback_vel: Vector3 = Vector3.ZERO
var _state_timer: float = 0.0
var _hitstun_timer: float = 0.0
var _hitstop_timer: float = 0.0
var _hitstop_shake_amp: float = 0.0
var _hitstop_shake_axis: Vector3 = Vector3.RIGHT
var _dash_dust_timer: float = 0.0
var _dash_afterimage_timer: float = 0.0
var _dash_release_grace: float = 0.0
var _dash_turn_timer: float = 0.0
var _guard_counter_timer: float = 0.0
var _air_dash_momentum: float = 1.0
var _air_weak_used: bool = false
var _air_strong_used: bool = false
var _air_special_used: bool = false

var _charge_elapsed: float = 0.0
var _charge_ready_pinged: bool = false
var _charge_telegraph_spawned: bool = false
var _attack_self_lift_done: bool = false
var _started_attack_on_floor: bool = true
var _was_on_floor_prev: bool = true
var _airborne_time: float = 0.0
var _prev_frame_vy: float = 0.0
var _total_stun_elapsed: float = 0.0
var _real_stun_frames: int = 0
var _ground_shadow: MeshInstance3D = null
var _ground_shadow_mat: StandardMaterial3D = null
var _grabbed_target: FighterBase = null
var _pending_knockdown: bool = false
var _pending_ground_bounce: bool = false
var _ground_bounce_done: bool = false
var _ground_bounce_vel_y: float = 7.8
var _last_attacker: FighterBase = null
var _ukemi_timer: float = 0.0
var _down_otg_used: bool = false
var _down_hit_recovery: bool = false
var _grab_cooldown: float = 0.0
var _no_mp_feedback_cd: float = 0.0
var _mp_gained_this_move: bool = false
var _awk_gained_this_move: bool = false
var _last_mp_spent_amount: float = 0.0
var _last_mp_spent_move_elapsed: float = 0.0
var _wall_bounce_cd: float = 0.0
var _wall_splat_entry_spd: float = 0.0
var _passthrough_lock_timer: float = 0.0
var _freeze_immunity_timer: float = 0.0
var _freeze_hit_count: int = 0
var _freeze_mash_cooldown: float = 0.0
var _freeze_immune_popup_cd: float = 0.0
var _last_freeze_mash_vec: Vector3 = Vector3.ZERO
var _attack_cast_seq: int = 0
var _last_ips_attacker_id: int = -1
var _last_ips_cast_seq: int = -1

# Attack / Combo tracking
var _active_move: Dictionary = {}
var _attack_elapsed: float = 0.0
var _attack_phase: String = "" # "windup", "active", "recovery"
var _attack_hit_done: bool = false
var _attack_landed_this_move: bool = false
var _last_attack_target: FighterBase = null
var _combo_cancel_chain: bool = false
var _multi_hit_stage: int = 0
var _special_mode: String = "" # "", "flame_rush", "flame_eruption", "flame_meteor", "cyber_slash", "cyber_phantom", "cyber_rain", "bat_swing", "air_dive", "esper_air_drop", "dash_attack", "guard_counter", "charge_break"
var _combo_step: int = 0
var _combo_kind: String = "" # "c", "x"
var _combo_reset_timer: float = 0.0
var _buffered_input: String = "" # "", "c", "x", "aim_c", "aim_x", "special", "ultimate", "jump"
var _buffered_special_slot: String = "" # "", "a_x", "d_x", "j_x"
var _buffer_timer: float = 0.0
var _locked_aim_point: Vector3 = Vector3.ZERO
var _has_locked_aim_point: bool = false
var _aim_manual_mode: bool = false
var _yasuo_q_stacks: int = 0
var _yasuo_q_timer: float = 0.0
var sonic_mark_target: FighterBase = null
var sonic_mark_timer: float = 0.0
var _sonic_mark_vfx_cd: float = 0.0
var slow_timer: float = 0.0
var slow_mult: float = 1.0
var _slow_vfx_cd: float = 0.0
var _dragon_kick_bowling_timer: float = 0.0
var _dragon_kick_kicker: FighterBase = null
var _dragon_kick_hit_ids: Array[int] = []
static var _acc_move_methods_cache: Dictionary = {}
static var _special_sync_cache: Dictionary = {}
var _rig_pose_arg_count: int = -1
var last_awakened_skill_event: Dictionary = {}

# Wave 15A/15B Shared Combat & Elite 6 Gimmick Telemetry
var hit_state: HitState = HitState.NONE
var hit_state_sub_kind: String = ""
var _otg_window_timer: float = 0.0
var _bound_rebound_pending: bool = false
var _bound_rebound_vy: float = 9.4
var _bounce_rebound_active: bool = false
var _force_hard_kd_on_land: bool = false
var _air_takeoff_grace_frames: int = 0
var hit_reaction_kind: String = "" # "light", "heavy", "body_crumple", "launch", "air_hit", "knockback", "ground_bounce", "wall_splat", "downed", ""
var hit_reaction_seq: int = 0
var attack_phase_name: String = "" # "windup", "active", "recovery", ""
var attack_phase_progress: float = 0.0
var active_rubber_stretch_len: float = 0.0
var active_rubber_limb: String = "right_arm"
var active_gear3_inflate: bool = false
var active_gear2_steam: bool = false
var active_zed_shadow_pos: Vector3 = Vector3.ZERO
var active_zed_shadow_facing: Vector3 = Vector3.FORWARD
var active_zed_shadow_timer: float = 0.0
var active_zed_shadow_attack_timer: float = 0.0
var active_law_room_pos: Vector3 = Vector3.ZERO
var active_law_room_radius: float = 5.2
var active_law_room_timer: float = 0.0
var active_leesin_mark_target_pos: Vector3 = Vector3.ZERO
var active_leesin_mark_timer: float = 0.0
var _law_room_vfx_cd: float = 0.0
var _zed_shadow_vfx_cd: float = 0.0

# Live hit-combo counter & technical combo ceiling / lab telemetry (for HUD)
var _hit_combo_count: int = 0
var _hit_combo_timer: float = 0.0
var _just_frame_hit_elapsed: float = -1.0
var _bounce_hit_landed_elapsed: float = -1.0
var _is_manual_v_air_chase: bool = false
var _bounce_magnet_target: FighterBase = null
var _just_frame_armed: bool = false
var _just_frame_hit_bonus_consumed: bool = false
var _buffered_just_frame: bool = false
var _just_frame_cancel_grace: float = 0.0
var combo_dash_cancels_used: int = 0
var combo_total_damage: float = 0.0
var combo_max_damage: float = 0.0
var combo_just_count: int = 0
var last_just_frame_timer: float = 0.0
var last_move_startup_f: int = 0
var last_move_recovery_f: int = 0

# Chase combo tracking
var _chase_target: FighterBase = null
var _locked_proj_target: FighterBase = null
var _chase_window_timer: float = 0.0
var _chase_kind: String = "" # "c", "x"
var _chase_step: int = 0
var _chase_elapsed: float = 0.0
var _chase_afterimage_timer: float = 0.0

# Visual hierarchy
var collision_shape: CollisionShape3D
var visual_root: Node3D
var sd_rig: SDCharacterRig
var _blade_trail_primary: BladeTrail3D
var _blade_trail_secondary: BladeTrail3D
var _trail_active_emitting: bool = false
var _trail_move_id: String = ""
var _trail_prev_tip_primary: Vector3 = Vector3.ZERO
var _trail_has_prev_primary: bool = false
var _trail_swing_vel_primary: Vector3 = Vector3.ZERO
var _trail_prev_tip_secondary: Vector3 = Vector3.ZERO
var _trail_has_prev_secondary: bool = false
var left_hand_attach: Node3D
var right_hand_attach: Node3D
var guard_shield: MeshInstance3D
var guard_shield_material: StandardMaterial3D
var held_item_visual: Node3D
var aim_ring: Node3D
var aim_range_ring: MeshInstance3D
var aim_crosshair: Node3D
var aim_dots: Array[MeshInstance3D] = []
var _aim_dot_mat: StandardMaterial3D
var _aim_ring_mat: StandardMaterial3D
var _aim_line: MeshInstance3D = null
var _aim_line_mat: StandardMaterial3D = null
var aim_cursor_pos: Vector3 = Vector3.ZERO
var _aim_was_active: bool = false
var _aim_locked_target: FighterBase = null
var _aim_anim_t: float = 0.0
var _aim_switch_cd: float = 0.0

# PVE / Enhancement Runtime Modifiers (strictly 1.0x / 0.0 neutral in standard PVP & HQ Training!)
var pve_atk_mult: float = 1.0
var pve_incoming_dmg_mult: float = 1.0
var pve_hp_mult: float = 1.0
var pve_hp_flat_bonus: float = 0.0
var pve_mp_mult: float = 1.0
var pve_mp_flat_bonus: float = 0.0
var pve_guard_hp_bonus: float = 0.0
var pve_mp_regen_mult: float = 1.0
var pve_mp_on_hit_mult: float = 1.0
var pve_mp_cost_mult: float = 1.0
var pve_cdr: float = 0.0
var pve_awk_dur_bonus: float = 0.0
var pve_awk_gain_mult: float = 1.0
var pve_move_speed_mult: float = 1.0
var pve_jump_mult: float = 1.0
var pve_gravity_mult: float = 1.0
var pve_kb_mult: float = 1.0
var pve_shield_hp: float = 0.0
var pve_max_shield_hp: float = 0.0
var pve_counter_mp_mult: float = 1.0
var pve_has_transcendent_crown: bool = false
var pve_crisis_cd: float = 0.0
var pve_damage_hook: Callable = Callable()
var boss_hit_hook: Callable = Callable()
var damage_taken_hook: Callable = Callable()

# PVP Victory / Taunt Emote runtime state (Zero P2W, 1-frame cancelable when not victory)
var active_emote_id: String = ""
var active_emote_elapsed: float = 0.0
var active_emote_is_victory: bool = false
var _active_emote_vfx: Node3D = null
var _active_emote_tagline_lbl: Node = null
var _local_emote_net_grace: float = 0.0

func _is_emote_grounded_now() -> bool:
	return is_on_floor() or (global_position.y <= 0.32 and absf(velocity.y) < 1.2) or _has_ground_below(0.45)

func _clear_emote_tagline_label() -> void:
	if is_instance_valid(_active_emote_tagline_lbl):
		var lbl_node := _active_emote_tagline_lbl
		_active_emote_tagline_lbl = null
		if lbl_node is Node3D:
			(lbl_node as Node3D).visible = false
		var par := lbl_node.get_parent()
		if par != null:
			par.remove_child(lbl_node)
		lbl_node.free()
	else:
		_active_emote_tagline_lbl = null

func _spawn_emote_tagline_label(tagline: String, acc_col: Color, vfx_style: String, duration: float) -> void:
	if tagline == "" or not VfxQualityFlags.is_enabled("ENABLE_COMBAT_TEXT_POPUPS", VfxQualityFlags.ENABLE_COMBAT_TEXT_POPUPS):
		return
	var host_parent: Node = vfx_parent if is_instance_valid(vfx_parent) else self
	var lbl := Label3D.new()
	lbl.name = "EmoteTaglineLabel"
	lbl.font = EMOTE_TAGLINE_FONT
	lbl.text = tagline
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.no_depth_test = true
	lbl.font_size = 56
	lbl.outline_size = 14
	lbl.pixel_size = 0.0034
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.modulate = acc_col.lightened(0.16)
	lbl.modulate.a = 1.0
	lbl.outline_modulate = Color(0.04, 0.05, 0.11, 0.98)
	var tag_y := 2.48 if vfx_style == "golden_crown" else EMOTE_TAGLINE_Y_OFFSET
	var tag_x := 0.0
	if vfx_style == "neon_l_hologram":
		# Offset horizontally beside the 3D Neon "L" hologram (head_y + 0.44) so zero overlap while staying inside 38-deg closeup!
		tag_x = 0.46
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	lbl.set_meta("_emote_tag_offset", Vector3(tag_x, tag_y, 0.0))
	host_parent.add_child(lbl)
	lbl.global_position = global_position + Vector3(tag_x, tag_y, 0.0)
	_active_emote_tagline_lbl = lbl

	var eff_dur := maxf(1.6, duration)
	var tween := lbl.create_tween()
	tween.set_parallel(true)
	tween.tween_property(lbl, "global_position:y", global_position.y + minf(2.50, tag_y + 0.02), eff_dur * 0.72).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_property(lbl, "modulate:a", 0.0, eff_dur * 0.25).set_delay(eff_dur * 0.75)
	tween.chain().tween_callback(lbl.queue_free)

func start_emote(emote_id: String, is_victory: bool = false, emit_net_signal: bool = true) -> bool:
	var clean_id := emote_id.strip_edges()
	if clean_id == "" and is_victory:
		clean_id = "emote_dust_shoulder"
	if not EMOTE_CATALOG.has_emote(clean_id) or is_dead_or_respawning:
		return false
	if not is_victory:
		if freeze_timer > 0.0 or not _is_emote_grounded_now() or not (state in [State.IDLE, State.MOVE]):
			return false
		state = State.IDLE
		velocity.x = 0.0
		velocity.z = 0.0
	else:
		_active_move = {}
		_attack_phase = ""
		_special_mode = ""
		if guard_shield:
			guard_shield.visible = false
		velocity.x = 0.0
		velocity.z = 0.0
		knockback_vel = Vector3.ZERO
		_hitstun_timer = 0.0
		if state != State.DEAD:
			state = State.IDLE
		facing_dir = Vector3(0.0, 0.0, 1.0)

	_clear_emote_tagline_label()
	EMOTE_ANIMATOR.clear_emote_vfx(self)
	if sd_rig != null:
		EMOTE_ANIMATOR.clear_emote_vfx(sd_rig)

	active_emote_id = clean_id
	active_emote_elapsed = 0.0
	active_emote_is_victory = is_victory
	_local_emote_net_grace = 0.48
	_active_emote_vfx = EMOTE_ANIMATOR.spawn_emote_vfx(sd_rig if sd_rig != null else self, clean_id, self)
	if sd_rig != null and sd_rig.has_method("apply_active_emote"):
		sd_rig.apply_active_emote(clean_id, 0.0, 0.0)
	_update_visual_facing()

	var info := EMOTE_CATALOG.get_emote(clean_id)
	var sfx_key := str(info.get("sfx", "emote_taunt_spark"))
	SfxHelper.play(self, sfx_key, -4.2)
	var tagline := str(info.get("tagline", ""))
	var acc_col: Color = info.get("accent_color", Color(1.0, 0.84, 0.28)) as Color
	var vfx_style := str(info.get("vfx_style", "none"))
	var dur_em := float(info.get("duration", 2.6))
	_spawn_emote_tagline_label(tagline, acc_col, vfx_style, dur_em)
	if emit_net_signal:
		emote_started.emit(clean_id, is_victory)
	return true

func cancel_emote(emit_net_signal: bool = true) -> void:
	var had_emote := (active_emote_id != "")
	_clear_emote_tagline_label()
	if not had_emote and _active_emote_vfx == null and get_node_or_null(EMOTE_ANIMATOR.EMOTE_VFX_NODE_NAME) == null:
		return
	active_emote_id = ""
	active_emote_elapsed = 0.0
	active_emote_is_victory = false
	_local_emote_net_grace = 0.0
	_active_emote_vfx = null
	EMOTE_ANIMATOR.clear_emote_vfx(self)
	if sd_rig != null:
		EMOTE_ANIMATOR.clear_emote_vfx(sd_rig)
		if sd_rig.has_method("reset_active_emote"):
			sd_rig.reset_active_emote()
		else:
			EMOTE_ANIMATOR.reset_emote_pose(sd_rig)
	_update_visual_facing()
	if had_emote and emit_net_signal:
		emote_cancelled.emit()

func reset_pve_modifiers(preserve_ratios: bool = true) -> void:
	pve_atk_mult = 1.0
	pve_incoming_dmg_mult = 1.0
	pve_hp_mult = 1.0
	pve_hp_flat_bonus = 0.0
	pve_mp_mult = 1.0
	pve_mp_flat_bonus = 0.0
	pve_guard_hp_bonus = 0.0
	pve_mp_regen_mult = 1.0
	pve_mp_on_hit_mult = 1.0
	pve_mp_cost_mult = 1.0
	pve_cdr = 0.0
	pve_awk_dur_bonus = 0.0
	pve_awk_gain_mult = 1.0
	pve_move_speed_mult = 1.0
	pve_jump_mult = 1.0
	pve_gravity_mult = 1.0
	pve_kb_mult = 1.0
	pve_shield_hp = 0.0
	pve_max_shield_hp = 0.0
	pve_counter_mp_mult = 1.0
	pve_has_transcendent_crown = false
	pve_crisis_cd = 0.0
	pve_damage_hook = Callable()
	boss_hit_hook = Callable()
	damage_taken_hook = Callable()
	recompute_resource_caps(not preserve_ratios, preserve_ratios)

func _get_start_mp() -> float:
	if training_infinite_mp:
		return max_mp
	return max_mp * (BODY_MORPH_START_MP_RATIO if body_morph_id != "" else START_MP_RATIO)

func recompute_resource_caps(reset_resources: bool = false, preserve_ratios: bool = true) -> void:
	if style_cfg.is_empty():
		return
	var hp_ratio := clampf(hp / max_hp, 0.0, 1.0) if max_hp > 0.0 else 1.0
	var old_max_hp := max_hp
	var base_hp := float(style_cfg.get("max_hp", 100.0))
	if body_morph_id == "" and style_id != CharacterStyleData.StyleId.AI_ENEMY and int(accessory_id) >= 0:
		base_hp = CharacterStyleData.get_mercenary_archetype_hp(int(accessory_id))
	var base_mp := float(style_cfg.get("max_mp", 100.0))
	max_hp = maxf(10.0, roundf(base_hp * pve_hp_mult + pve_hp_flat_bonus))
	max_mp = maxf(20.0, roundf(base_mp * pve_mp_mult + pve_mp_flat_bonus))
	max_guard_hp = MAX_GUARD_HP + pve_guard_hp_bonus
	if reset_resources:
		hp = max_hp
		mp = _get_start_mp()
		mp_noncombat_idle_sec = 0.0
		is_mp_decaying = false
		guard_hp = max_guard_hp
	elif preserve_ratios:
		hp = maxf(1.0, roundf(hp_ratio * max_hp)) if hp > 0.0 else 0.0
		mp = minf(mp, max_mp)
		guard_hp = minf(guard_hp, max_guard_hp)
	else:
		if max_hp > old_max_hp and hp > 0.0:
			hp = minf(max_hp, hp + (max_hp - old_max_hp))
		else:
			hp = minf(hp, max_hp)
		mp = minf(mp, max_mp)
		guard_hp = minf(guard_hp, max_guard_hp)
	stats_changed.emit()

func is_allied_with(other: Node) -> bool:
	if other == null or other == self:
		return true
	if team_id < 0:
		return false
	if other is FighterBase:
		return (other as FighterBase).team_id == team_id
	return false

func get_effective_stats() -> Dictionary:
	if body_morph_id != "" and style_cfg.has("stats"):
		return (style_cfg["stats"] as Dictionary).duplicate()
	return CharacterStyleData.get_effective_stats(style_id, accessory_id)

func get_str_mult() -> float:
	if body_morph_id != "":
		# BodyMorphData already encodes exact per-body damage numbers (Heavy high return vs Agile multi-hit)
		var bm := 1.0
		if is_awakened:
			bm *= 1.22
		return bm * pve_atk_mult
	var st: int = int(get_effective_stats()["str"])
	var m := 0.65 + 0.07 * float(st)
	if is_awakened:
		m *= 1.38 if awakening_stage >= 2 else 1.25
	return m * pve_atk_mult

func get_speed_mult() -> float:
	var spd_m := 1.0
	if body_morph_id != "":
		spd_m = float(style_cfg.get("speed_mult", 1.0))
	else:
		var spd: int = int(get_effective_stats()["spd"])
		spd_m = float(style_cfg.get("speed_mult", 1.0)) * (0.85 + 0.03 * float(spd))
	if is_awakened:
		spd_m *= 1.24 if awakening_stage >= 2 else 1.18
	if slow_timer > 0.0:
		spd_m *= clampf(slow_mult, 0.25, 1.0)
	return spd_m * pve_move_speed_mult

func get_jump_mult() -> float:
	var jmp_m := 1.0
	if body_morph_id != "":
		jmp_m = float(style_cfg.get("jump_mult", 1.0))
	else:
		var jmp: int = int(get_effective_stats()["jmp"])
		jmp_m = float(style_cfg.get("jump_mult", 1.0)) * (0.875 + 0.025 * float(jmp))
	if is_awakened:
		jmp_m *= 1.06
	return jmp_m * pve_jump_mult

func get_def_mult() -> float:
	if body_morph_id != "":
		return 1.0
	var df: int = int(get_effective_stats()["def"])
	return 1.25 - 0.05 * float(df)

func get_aim_range() -> float:
	var tc: int = int(get_effective_stats()["tec"])
	return 7.5 + 0.9 * float(tc)

func get_effective_skill_accessory_id() -> int:
	return skill_source_accessory_id if skill_source_accessory_id >= 0 else int(accessory_id)

func set_skill_source_accessory(acc_id: int) -> void:
	skill_source_accessory_id = acc_id
	stats_changed.emit()

func set_decoupled_skill(slot_key: String, skill_id: String) -> void:
	var sk := slot_key.strip_edges()
	if sk == "":
		return
	if skill_id == "":
		decoupled_skill_slots.erase(sk)
	else:
		decoupled_skill_slots[sk] = skill_id
	stats_changed.emit()

func clear_decoupled_skills() -> void:
	decoupled_skill_slots.clear()
	skill_source_accessory_id = -1
	stats_changed.emit()

func reset_combo_lab_records() -> void:
	combo_total_damage = 0.0
	combo_max_damage = 0.0
	combo_just_count = 0
	combo_dash_cancels_used = 0
	last_just_frame_timer = 0.0
	last_move_startup_f = 0
	last_move_recovery_f = 0
	_hud_dirty = true
	stats_changed.emit()

func _get_skill_source_cfg() -> Dictionary:
	if skill_source_accessory_id >= 0:
		var src_cfg := CharacterStyleData.get_accessory_config(skill_source_accessory_id as CharacterStyleData.AccessoryId)
		if not src_cfg.is_empty():
			return src_cfg
	return accessory_cfg

func set_mypage_skill_loadout(loadout: Dictionary) -> void:
	if loadout.is_empty():
		mypage_skill_loadout = {}
		return
	mypage_skill_loadout = {
		"skill_zc": str(loadout.get("skill_zc", "zc_base")).strip_edges(),
		"skill_zx": str(loadout.get("skill_zx", "zx_base")).strip_edges(),
		"skill_zxc": str(loadout.get("skill_zxc", "zxc_base")).strip_edges(),
	}

func _get_active_mypage_skill_id(slot: String) -> String:
	if body_morph_id == "" or mypage_skill_loadout.is_empty():
		return ""
	var sid := str(mypage_skill_loadout.get(slot, "")).strip_edges()
	if sid == "" or sid.ends_with("_base") or sid.ends_with("_none"):
		return ""
	return sid

func _get_special_cost(is_dash: bool = false, is_air: bool = false) -> float:
	var slot_key := "j_x" if is_air else ("d_x" if is_dash else "a_x")
	if slot_key == "a_x":
		var mp_zxc_id := _get_active_mypage_skill_id("skill_zxc")
		if mp_zxc_id != "":
			var meta := MY_PAGE_STORE.get_skill_meta("skill_zxc", mp_zxc_id)
			var c_val := float(meta.get("mp_cost", 40.0))
			if c_val > 0.0:
				return c_val * pve_mp_cost_mult
	if body_morph_id != "" and style_cfg.has("specials"):
		var sp_map: Dictionary = style_cfg["specials"] as Dictionary
		if sp_map.has(slot_key):
			return float((sp_map[slot_key] as Dictionary).get("mp_cost", 24.0)) * pve_mp_cost_mult
	if decoupled_skill_slots.has(slot_key):
		var ov := SKILL_REGISTRY.get_skill_by_id(str(decoupled_skill_slots[slot_key]))
		if not ov.is_empty() and ov.has("mp_cost"):
			return float(ov["mp_cost"]) * pve_mp_cost_mult
	var src_cfg := _get_skill_source_cfg()
	var base := float(src_cfg.get("mp_cost", 30.0))
	if is_dash:
		base = float(src_cfg.get("dash_mp_cost", 24.0))
	elif is_air:
		base = float(src_cfg.get("air_mp_cost", 22.0))
	return base * pve_mp_cost_mult

func _get_aim_weak_cost() -> float:
	var mp_zc_id := _get_active_mypage_skill_id("skill_zc")
	if mp_zc_id != "":
		var meta := MY_PAGE_STORE.get_skill_meta("skill_zc", mp_zc_id)
		var c_val := float(meta.get("mp_cost", 20.0))
		if c_val > 0.0:
			return c_val * pve_mp_cost_mult
	if body_morph_id != "" and style_cfg.has("specials"):
		var sp_map: Dictionary = style_cfg["specials"] as Dictionary
		if sp_map.has("a_s"):
			return float((sp_map["a_s"] as Dictionary).get("mp_cost", 12.0)) * pve_mp_cost_mult
	if decoupled_skill_slots.has("a_s"):
		var ov := SKILL_REGISTRY.get_skill_by_id(str(decoupled_skill_slots["a_s"]))
		if not ov.is_empty() and ov.has("mp_cost"):
			return float(ov["mp_cost"]) * pve_mp_cost_mult
	return float(_get_skill_source_cfg().get("aim_weak_mp_cost", 12.0)) * pve_mp_cost_mult

func _get_aim_strong_cost() -> float:
	var mp_zx_id := _get_active_mypage_skill_id("skill_zx")
	if mp_zx_id != "":
		var meta := MY_PAGE_STORE.get_skill_meta("skill_zx", mp_zx_id)
		var c_val := float(meta.get("mp_cost", 25.0))
		if c_val > 0.0:
			return c_val * pve_mp_cost_mult
	if body_morph_id != "" and style_cfg.has("specials"):
		var sp_map: Dictionary = style_cfg["specials"] as Dictionary
		if sp_map.has("a_b"):
			return float((sp_map["a_b"] as Dictionary).get("mp_cost", 20.0)) * pve_mp_cost_mult
	if decoupled_skill_slots.has("a_b"):
		var ov := SKILL_REGISTRY.get_skill_by_id(str(decoupled_skill_slots["a_b"]))
		if not ov.is_empty() and ov.has("mp_cost"):
			return float(ov["mp_cost"]) * pve_mp_cost_mult
	return float(_get_skill_source_cfg().get("aim_strong_mp_cost", 20.0)) * pve_mp_cost_mult

func _get_guard_counter_cost() -> float:
	return GUARD_COUNTER_MP_COST * pve_mp_cost_mult * pve_counter_mp_mult

func _has_enough_mp(cost: float) -> bool:
	if training_infinite_mp:
		return true
	return mp + 0.001 >= cost

func _consume_mp(cost: float) -> bool:
	if training_infinite_mp:
		mp = max_mp
		_last_mp_spent_amount = 0.0
		_last_mp_spent_move_elapsed = 0.0
		stats_changed.emit()
		return true
	if mp + 0.001 < cost:
		return false
	mp = maxf(0.0, mp - cost)
	_last_mp_spent_amount = cost
	_last_mp_spent_move_elapsed = 0.0
	_hud_dirty = true
	stats_changed.emit()
	return true

func refund_recent_skew_mp() -> bool:
	if training_infinite_mp or _last_mp_spent_amount <= 0.0 or _last_mp_spent_move_elapsed > 0.08:
		return false
	mp = minf(max_mp, mp + _last_mp_spent_amount)
	_last_mp_spent_amount = 0.0
	_hud_dirty = true
	stats_changed.emit()
	return true

func _notify_insufficient_mp(cost: float) -> void:
	if _no_mp_feedback_cd > 0.0:
		return
	_no_mp_feedback_cd = 0.45
	VfxHelper.spawn_floating_text(vfx_parent, global_position + Vector3(0.0, 2.25, 0.0), "MP 부족 (%d 필요)!" % int(ceil(cost)), Color(1.0, 0.42, 0.35), 1.0)
	SfxHelper.play(vfx_parent, "guard", -12.0, 0.68)

func _trigger_mp_misfire(cost: float) -> void:
	_notify_insufficient_mp(cost)
	_special_mode = "mp_misfire"
	_active_move = {
		"id": "mp_misfire",
		"label": "MP 부족 불발!",
		"damage": 0.0,
		"windup": 0.04,
		"active": 0.01,
		"recovery": 0.14,
		"kb_horiz": 0.0,
		"kb_vert": 0.0,
		"hitstun": 0.0,
		"radius": 0.0,
		"is_strong_mp": false,
		"gains_mp": false,
		"opens_chase": false,
		"spawns_projectile": false,
		"fx_color": Color(0.55, 0.62, 0.72),
	}
	VfxHelper.spawn_dust(vfx_parent, global_position + Vector3(0.0, 0.7, 0.0), 3)
	_begin_attack_state()

func _ready() -> void:
	add_to_group("fighters")
	collision_layer = 2
	collision_mask = 1
	if style_id != CharacterStyleData.StyleId.AI_ENEMY:
		style_id = CharacterStyleData.get_mercenary_native_style(int(accessory_id)) as CharacterStyleData.StyleId
	_ensure_hierarchy()
	apply_style(style_id, true)
	equip_accessory(accessory_id)
	_ensure_hit_state_vfx_binding.call_deferred()  # parent is still busy adding children during _ready

func _ensure_hierarchy() -> void:
	collision_shape = CollisionShape3D.new()
	var cap_shape := CapsuleShape3D.new()
	cap_shape.radius = 0.42
	cap_shape.height = 1.75
	collision_shape.shape = cap_shape
	collision_shape.position = Vector3(0.0, 0.875, 0.0)
	add_child(collision_shape)

	visual_root = Node3D.new()
	visual_root.name = "VisualRoot"
	add_child(visual_root)

	sd_rig = SDCharacterRig.new()
	_rig_pose_arg_count = -1
	sd_rig.build()
	visual_root.add_child(sd_rig)
	_suppress_c_grade_wakeup_capsule()

	_blade_trail_primary = BLADE_TRAIL_SCRIPT.new()
	_blade_trail_primary.name = "BladeTrailPrimary"
	visual_root.add_child(_blade_trail_primary)

	_blade_trail_secondary = BLADE_TRAIL_SCRIPT.new()
	_blade_trail_secondary.name = "BladeTrailSecondary"
	visual_root.add_child(_blade_trail_secondary)

	left_hand_attach = sd_rig.left_hand_attach
	right_hand_attach = sd_rig.right_hand_attach

	held_item_visual = Node3D.new()
	held_item_visual.name = "HeldItemVisual"
	right_hand_attach.add_child(held_item_visual)

	guard_shield = MeshInstance3D.new()
	guard_shield.name = "GuardShield"
	guard_shield.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	guard_shield.mesh = _get_anime_guard_crest_mesh()
	guard_shield.position = Vector3(0.0, 1.02, 0.52)
	guard_shield.rotation_degrees = Vector3(-8.0, 18.0, 0.0)
	var smat := StandardMaterial3D.new()
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smat.vertex_color_use_as_albedo = true
	smat.albedo_color = Color(0.28, 0.88, 1.0, 0.88)
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.cull_mode = BaseMaterial3D.CULL_DISABLED
	guard_shield_material = smat
	guard_shield.set_surface_override_material(0, smat)
	if guard_shield.mesh.get_surface_count() > 1:
		guard_shield.set_surface_override_material(1, _get_anime_guard_ink_mat())
	guard_shield.visible = false
	visual_root.add_child(guard_shield)

	# Wave 20: Crisp Floor-Pinned Contact Shadow Disc (stays glued to arena floor during jumps so 3D jump height pops unmistakably!)
	_ground_shadow = MeshInstance3D.new()
	_ground_shadow.name = "GroundContactShadow"
	_ground_shadow.top_level = true
	_ground_shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var sh_cyl := CylinderMesh.new()
	sh_cyl.top_radius = 0.56
	sh_cyl.bottom_radius = 0.58
	sh_cyl.height = 0.012
	sh_cyl.radial_segments = 18
	_ground_shadow.mesh = sh_cyl
	_ground_shadow_mat = StandardMaterial3D.new()
	_ground_shadow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ground_shadow_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ground_shadow_mat.albedo_color = Color(0.03, 0.04, 0.08, 0.56)
	_ground_shadow_mat.no_depth_test = false
	_ground_shadow.material_override = _ground_shadow_mat
	add_child(_ground_shadow)

	# 1) Ground TEC Aim Range Perimeter Ring (lightweight state node — keeps compatibility without heavy Torus shadow/render cost)
	aim_range_ring = MeshInstance3D.new()
	aim_range_ring.name = "AimRangeRing"
	aim_range_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	aim_range_ring.visible = false
	add_child(aim_range_ring)

	# 2) Movable Ground Target Lock-On Brackets (pulsing cyan-gold under-foot lock-on brackets + center ring!)
	aim_ring = Node3D.new()
	aim_ring.name = "AimCursorRoot"
	aim_ring.top_level = true
	aim_ring.visible = false
	_aim_ring_mat = StandardMaterial3D.new()
	_aim_ring_mat.albedo_color = Color(0.22, 0.96, 1.0, 0.94)
	_aim_ring_mat.emission_enabled = true
	_aim_ring_mat.emission = Color(0.22, 0.96, 1.0)
	_aim_ring_mat.emission_energy_multiplier = 2.8
	_aim_ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_aim_ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_aim_ring_mat.no_depth_test = true

	var _aim_gold_mat := StandardMaterial3D.new()
	_aim_gold_mat.albedo_color = Color(1.0, 0.86, 0.22, 0.96)
	_aim_gold_mat.emission_enabled = true
	_aim_gold_mat.emission = Color(1.0, 0.86, 0.22)
	_aim_gold_mat.emission_energy_multiplier = 3.2
	_aim_gold_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_aim_gold_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_aim_gold_mat.no_depth_test = true

	var outer_r := MeshInstance3D.new()
	var ot := TorusMesh.new()
	ot.inner_radius = 0.72
	ot.outer_radius = 0.84
	ot.rings = 24
	outer_r.mesh = ot
	outer_r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	outer_r.material_override = _aim_ring_mat
	aim_ring.add_child(outer_r)

	var inner_r := MeshInstance3D.new()
	var it := TorusMesh.new()
	it.inner_radius = 0.30
	it.outer_radius = 0.38
	it.rings = 18
	inner_r.mesh = it
	inner_r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	inner_r.material_override = _aim_gold_mat
	aim_ring.add_child(inner_r)

	# Four glowing L-shaped under-foot lock-on corner brackets (reused static meshes, 0 runtime allocations)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var bx := MeshInstance3D.new()
			var bxm := BoxMesh.new()
			bxm.size = Vector3(0.36, 0.05, 0.09)
			bx.mesh = bxm
			bx.position = Vector3(sx * 0.72, 0.02, sz * 0.88)
			bx.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			bx.material_override = _aim_gold_mat
			aim_ring.add_child(bx)

			var bz := MeshInstance3D.new()
			var bzm := BoxMesh.new()
			bzm.size = Vector3(0.09, 0.05, 0.36)
			bz.mesh = bzm
			bz.position = Vector3(sx * 0.88, 0.02, sz * 0.72)
			bz.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			bz.material_override = _aim_gold_mat
			aim_ring.add_child(bz)

	for dir_v in [Vector3(1.0, 0.0, 0.0), Vector3(-1.0, 0.0, 0.0), Vector3(0.0, 0.0, 1.0), Vector3(0.0, 0.0, -1.0)]:
		var tick := MeshInstance3D.new()
		var tbm := BoxMesh.new()
		tbm.size = Vector3(0.36, 0.04, 0.08) if absf(dir_v.x) > 0.5 else Vector3(0.08, 0.04, 0.36)
		tick.mesh = tbm
		tick.position = dir_v * 1.04
		tick.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		tick.material_override = _aim_ring_mat
		aim_ring.add_child(tick)
	add_child(aim_ring)

	# 3) Overhead Rotating Cyan-Gold Diamond Target Ring (reused lightweight indicator above locked target!)
	aim_crosshair = Node3D.new()
	aim_crosshair.name = "AimLockMarker"
	aim_crosshair.top_level = true
	aim_crosshair.visible = false
	var ch_cyan := StandardMaterial3D.new()
	ch_cyan.albedo_color = Color(0.22, 0.96, 1.0, 0.96)
	ch_cyan.emission_enabled = true
	ch_cyan.emission = Color(0.22, 0.96, 1.0)
	ch_cyan.emission_energy_multiplier = 3.4
	ch_cyan.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ch_cyan.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ch_cyan.no_depth_test = true

	var ch_gold := StandardMaterial3D.new()
	ch_gold.albedo_color = Color(1.0, 0.86, 0.22, 0.98)
	ch_gold.emission_enabled = true
	ch_gold.emission = Color(1.0, 0.86, 0.22)
	ch_gold.emission_energy_multiplier = 3.8
	ch_gold.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ch_gold.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ch_gold.no_depth_test = true

	var d_ring := MeshInstance3D.new()
	var drm := TorusMesh.new()
	drm.inner_radius = 0.42
	drm.outer_radius = 0.52
	drm.rings = 4
	drm.ring_segments = 6
	d_ring.mesh = drm
	d_ring.rotation_degrees.y = 45.0
	d_ring.position = Vector3(0.0, 0.24, 0.0)
	d_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	d_ring.material_override = ch_cyan
	aim_crosshair.add_child(d_ring)

	var cone := MeshInstance3D.new()
	cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var cm := CylinderMesh.new()
	cm.top_radius = 0.26
	cm.bottom_radius = 0.01
	cm.height = 0.42
	cm.radial_segments = 4
	cone.mesh = cm
	cone.material_override = ch_gold
	aim_crosshair.add_child(cone)
	add_child(aim_crosshair)

	# 4) Thin Cyan-Gold Aiming Line from fighter toward Z-locked target (reused single BoxMesh, 0 OmniLight3D)
	_aim_line = MeshInstance3D.new()
	_aim_line.name = "AimLockLine"
	_aim_line.top_level = true
	_aim_line.visible = false
	_aim_line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var alm := BoxMesh.new()
	alm.size = Vector3(0.055, 0.04, 1.0)
	_aim_line.mesh = alm
	_aim_line_mat = StandardMaterial3D.new()
	_aim_line_mat.albedo_color = Color(0.28, 0.96, 1.0, 0.78)
	_aim_line_mat.emission_enabled = true
	_aim_line_mat.emission = Color(0.28, 0.96, 1.0)
	_aim_line_mat.emission_energy_multiplier = 2.6
	_aim_line_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_aim_line_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_aim_line_mat.no_depth_test = true
	_aim_line.material_override = _aim_line_mat
	add_child(_aim_line)
	aim_dots.clear()

func can_swap_loadout() -> bool:
	return not is_dead_or_respawning and (state in [State.IDLE, State.MOVE, State.DASH, State.BRAKE])

static func _is_auto_fighter_name(nm: String) -> bool:
	if _auto_name_set.is_empty():
		for base_n in ["", "Fighter", "격투가", "스파이", "에스퍼", "검사", "근접", "기동", "마도", "검객", "용병", "AI 파이터", "날렵이", "평범이", "뚱이"]:
			_auto_name_set[base_n] = true
		for a_id in CharacterStyleData.get_all_accessory_ids():
			var ac := CharacterStyleData.get_accessory_config(a_id)
			var an := str(ac.get("name", ""))
			if an != "":
				_auto_name_set[an] = true
	return _auto_name_set.has(nm)

func apply_style(new_style: CharacterStyleData.StyleId, reset_resources: bool = false) -> void:
	style_id = new_style
	style_cfg = CharacterStyleData.get_style_config(style_id)
	if net_peer_id == 0 and _is_auto_fighter_name(fighter_name):
		if style_id == CharacterStyleData.StyleId.AI_ENEMY:
			fighter_name = "AI 파이터"
		elif not accessory_cfg.is_empty():
			fighter_name = str(accessory_cfg.get("name", "용병"))
	recompute_resource_caps(reset_resources, not reset_resources)

	var radius: float = style_cfg["capsule_radius"]
	var height: float = style_cfg["capsule_height"]
	if collision_shape and collision_shape.shape is CapsuleShape3D:
		var cs := collision_shape.shape as CapsuleShape3D
		cs.radius = radius
		cs.height = height
		collision_shape.position.y = height * 0.5

	if sd_rig:
		sd_rig.apply_style_visuals(style_id, style_cfg)

	stats_changed.emit()

func equip_accessory(new_acc: CharacterStyleData.AccessoryId) -> void:
	if is_awakened:
		_end_awakening()
	_clear_blade_trails()
	if body_morph_id != "":
		body_morph_id = ""
	accessory_id = new_acc
	accessory_cfg = CharacterStyleData.get_accessory_config(accessory_id)
	var native_style := CharacterStyleData.get_mercenary_native_style(int(new_acc)) as CharacterStyleData.StyleId
	if style_id != CharacterStyleData.StyleId.AI_ENEMY and style_id != native_style:
		apply_style(native_style, false)
	elif style_id != CharacterStyleData.StyleId.AI_ENEMY:
		recompute_resource_caps(false, hp < max_hp * 0.99)
	if net_peer_id == 0 and _is_auto_fighter_name(fighter_name):
		fighter_name = str(accessory_cfg.get("name", "용병"))
	_rebuild_accessory_visuals()
	stats_changed.emit()

func equip_body_morph(body_id: String, reset_resources: bool = false) -> void:
	if not BODY_MORPH.is_valid_body_id(body_id):
		return
	if is_awakened:
		_end_awakening()
	_clear_blade_trails()
	if not BODY_MORPH.is_valid_weapon_id(body_weapon_id):
		body_weapon_id = BODY_MORPH.WEAPON_BARE
	var cfg := BODY_MORPH.get_body_weapon_config(body_id, body_weapon_id)
	if JUNGWON_PROFILE.is_jungwon(self):
		cfg = JUNGWON_PROFILE.apply_jungwon_overrides(cfg, body_id, body_weapon_id)
	body_morph_id = body_id
	accessory_id = BODY_MORPH.get_backing_accessory_id(body_id)
	var native_st := int(cfg.get("native_style", int(CharacterStyleData.StyleId.BRAWLER))) as CharacterStyleData.StyleId
	if style_id != CharacterStyleData.StyleId.AI_ENEMY:
		style_id = native_st
	style_cfg = cfg
	var wmeta := BODY_MORPH.get_weapon_meta(body_weapon_id)
	accessory_cfg = {
		"name": str(cfg["name"]),
		"short": str(cfg["short"]),
		"weapon_name": str(wmeta.get("name", "맨손 타격")),
		"color": cfg["color"] as Color,
		"desc": str(cfg["gimmick"]),
		"universe": "3체형",
		"aim_weak_mp_cost": float((cfg["specials"]["a_s"] as Dictionary).get("mp_cost", 12.0)),
		"aim_strong_mp_cost": float((cfg["specials"]["a_b"] as Dictionary).get("mp_cost", 20.0)),
		"mp_cost": float((cfg["specials"]["a_x"] as Dictionary).get("mp_cost", 30.0)),
		"dash_mp_cost": float((cfg["specials"]["d_x"] as Dictionary).get("mp_cost", 18.0)),
		"air_mp_cost": float((cfg["specials"]["j_x"] as Dictionary).get("mp_cost", 20.0)),
	}
	if net_peer_id == 0 and _is_auto_fighter_name(fighter_name):
		fighter_name = str(cfg["name"])
	var radius: float = float(cfg.get("capsule_radius", 0.40))
	var height: float = float(cfg.get("capsule_height", 1.75))
	if collision_shape and collision_shape.shape is CapsuleShape3D:
		var cs := collision_shape.shape as CapsuleShape3D
		cs.radius = radius
		cs.height = height
		collision_shape.position.y = height * 0.5
	recompute_resource_caps(reset_resources, not reset_resources)
	awakening_gauge = 0.0
	awakening_used_this_round = false
	if not is_instance_valid(held_item_visual) and right_hand_attach != null and is_instance_valid(right_hand_attach):
		held_item_visual = Node3D.new()
		held_item_visual.name = "HeldItemVisual"
		right_hand_attach.add_child(held_item_visual)
	if sd_rig:
		sd_rig.apply_body_morph_visuals(body_id, held_item_visual if is_instance_valid(held_item_visual) else null, body_weapon_id)
	stats_changed.emit()


func equip_body_weapon(weapon_id: String, reset_resources: bool = false) -> void:
	var clean_w := weapon_id if BODY_MORPH.is_valid_weapon_id(weapon_id) else BODY_MORPH.WEAPON_BARE
	if clean_w == body_weapon_id and body_morph_id != "":
		return
	body_weapon_id = clean_w
	if body_morph_id != "":
		equip_body_morph(body_morph_id, reset_resources)


func set_fighter_combat_profile(prof: String, reset_resources: bool = false) -> void:
	combat_profile = "" if prof == "" else JUNGWON_PROFILE.normalize_profile(prof)
	refresh_combat_profile(reset_resources)


func refresh_combat_profile(reset_resources: bool = false) -> void:
	if body_morph_id != "":
		equip_body_morph(body_morph_id, reset_resources)

func _rebuild_accessory_visuals() -> void:
	var color: Color = accessory_cfg.get("color", Color.RED)
	if sd_rig and sd_rig.apply_accessory_visuals(int(accessory_id), color, held_item_visual):
		return
	for child in left_hand_attach.get_children():
		if child != held_item_visual:
			child.queue_free()
	for child in right_hand_attach.get_children():
		if child != held_item_visual:
			child.queue_free()
	if sd_rig and sd_rig.accessory_head_attach:
		for child in sd_rig.accessory_head_attach.get_children():
			child.queue_free()
	if sd_rig and sd_rig.accessory_back_attach:
		for child in sd_rig.accessory_back_attach.get_children():
			child.queue_free()

	var head_root: Node3D = sd_rig.accessory_head_attach if sd_rig else null
	var back_root: Node3D = sd_rig.accessory_back_attach if sd_rig else null

	if accessory_id == CharacterStyleData.AccessoryId.FLAME_GAUNTLET:
		# One Piece Flame-Flame Fruit style: sleek flame energy gauntlets + orange cowboy hat + flame halo!
		for hand in [left_hand_attach, right_hand_attach]:
			var cuff := MeshInstance3D.new()
			var cmesh := CylinderMesh.new()
			cmesh.top_radius = 0.115
			cmesh.bottom_radius = 0.105
			cmesh.height = 0.12
			cuff.mesh = cmesh
			cuff.position = Vector3(0.0, 0.05, 0.0)
			var cmat := StandardMaterial3D.new()
			cmat.albedo_color = Color(0.18, 0.12, 0.10)
			cuff.material_override = cmat
			hand.add_child(cuff)

			var orb := MeshInstance3D.new()
			var sp := SphereMesh.new()
			sp.radius = 0.165
			sp.height = 0.34
			orb.mesh = sp
			var mat := StandardMaterial3D.new()
			mat.albedo_color = Color(color.r, color.g, color.b, 0.68)
			mat.emission_enabled = true
			mat.emission = color
			mat.emission_energy_multiplier = 2.2
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			orb.material_override = mat
			hand.add_child(orb)
		if head_root:
			_add_acc_cylinder(head_root, 0.56, 0.58, 0.05, Vector3(0.0, 0.56, 0.0), Color(0.95, 0.44, 0.10))
			_add_acc_cylinder(head_root, 0.30, 0.34, 0.24, Vector3(0.0, 0.68, 0.0), Color(0.92, 0.38, 0.08))
			_add_acc_torus(head_root, 0.31, 0.36, Vector3(0.0, 0.60, 0.0), Color(0.95, 0.14, 0.12), true)
		if back_root:
			var ring := _add_acc_torus(back_root, 0.34, 0.40, Vector3(0.0, 0.05, -0.10), color, true)
			ring.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	elif accessory_id == CharacterStyleData.AccessoryId.CYBER_BLADE:
		var blade_root := Node3D.new()
		var blade := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.08, 0.12, 1.38)
		blade.mesh = box
		blade.position = Vector3(0.0, 0.0, 0.68)
		var mat := StandardMaterial3D.new()
		mat.albedo_color = color
		mat.emission_enabled = true
		mat.emission = color
		mat.emission_energy_multiplier = 2.2
		blade.material_override = mat
		blade_root.add_child(blade)

		var hilt := MeshInstance3D.new()
		var hbox := BoxMesh.new()
		hbox.size = Vector3(0.24, 0.14, 0.14)
		hilt.mesh = hbox
		hilt.position = Vector3(0.0, 0.0, 0.04)
		var hmat := StandardMaterial3D.new()
		hmat.albedo_color = Color(0.15, 0.2, 0.28)
		hilt.material_override = hmat
		blade_root.add_child(hilt)
		right_hand_attach.add_child(blade_root)
		if back_root:
			# Twin cyber energy wings!
			for side in [-1.0, 1.0]:
				var wing := MeshInstance3D.new()
				var wm := BoxMesh.new()
				wm.size = Vector3(0.55, 0.14, 0.06)
				wing.mesh = wm
				wing.position = Vector3(side * 0.36, 0.12, -0.06)
				wing.rotation_degrees = Vector3(0.0, -side * 18.0, side * 24.0)
				wing.material_override = mat
				back_root.add_child(wing)
	elif accessory_id == CharacterStyleData.AccessoryId.GRAVITY_HAMMER:
		var hammer_root := Node3D.new()
		var shaft := MeshInstance3D.new()
		var scyl := CylinderMesh.new()
		scyl.top_radius = 0.055
		scyl.bottom_radius = 0.055
		scyl.height = 1.25
		shaft.mesh = scyl
		shaft.rotation_degrees = Vector3(85.0, 0.0, 0.0)
		shaft.position = Vector3(0.0, 0.0, 0.56)
		var sm := StandardMaterial3D.new()
		sm.albedo_color = Color(0.22, 0.18, 0.28)
		sm.metallic = 0.6
		shaft.material_override = sm
		hammer_root.add_child(shaft)

		var head := MeshInstance3D.new()
		var hbox := BoxMesh.new()
		hbox.size = Vector3(0.56, 0.42, 0.42)
		head.mesh = hbox
		head.position = Vector3(0.0, 0.05, 1.12)
		var hm := StandardMaterial3D.new()
		hm.albedo_color = color
		hm.emission_enabled = true
		hm.emission = color
		hm.emission_energy_multiplier = 1.9
		head.material_override = hm
		hammer_root.add_child(head)
		right_hand_attach.add_child(hammer_root)
		if head_root:
			# Emperor twin curved horns!
			for side in [-1.0, 1.0]:
				var horn := _add_acc_cylinder(head_root, 0.02, 0.075, 0.36, Vector3(side * 0.26, 0.62, 0.04), Color(0.92, 0.86, 0.72))
				horn.rotation_degrees = Vector3(12.0, 0.0, -side * 32.0)
		if back_root:
			var gring := _add_acc_torus(back_root, 0.42, 0.48, Vector3(0.0, 0.08, -0.10), color, true)
			gring.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	elif accessory_id == CharacterStyleData.AccessoryId.LIGHTNING_CLAW:
		# Naruto Shinobi Lightning style: Chidori orbs + Konoha forehead protector + giant ninja scroll!
		for hand in [left_hand_attach, right_hand_attach]:
			var orb := MeshInstance3D.new()
			var sp := SphereMesh.new()
			sp.radius = 0.22
			sp.height = 0.44
			orb.mesh = sp
			var mat := StandardMaterial3D.new()
			mat.albedo_color = Color(0.35, 0.82, 1.0, 0.90)
			mat.emission_enabled = true
			mat.emission = color
			mat.emission_energy_multiplier = 3.0
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			orb.material_override = mat
			hand.add_child(orb)
		if head_root:
			# Ninja headband + shiny silver forehead plate!
			var hb := MeshInstance3D.new()
			var hbm := BoxMesh.new()
			hbm.size = Vector3(0.62, 0.11, 0.58)
			hb.mesh = hbm
			hb.position = Vector3(0.0, 0.42, 0.0)
			var hbmat := StandardMaterial3D.new()
			hbmat.albedo_color = Color(0.10, 0.14, 0.28)
			hb.material_override = hbmat
			head_root.add_child(hb)
			var plate := MeshInstance3D.new()
			var pm := BoxMesh.new()
			pm.size = Vector3(0.28, 0.10, 0.05)
			plate.mesh = pm
			plate.position = Vector3(0.0, 0.42, 0.29)
			var pmat := StandardMaterial3D.new()
			pmat.albedo_color = Color(0.84, 0.90, 0.96)
			pmat.metallic = 0.9
			pmat.roughness = 0.18
			plate.material_override = pmat
			head_root.add_child(plate)
		if back_root:
			# Ninja battle scroll strapped across back + electric aura ring!
			var scr := _add_acc_cylinder(back_root, 0.11, 0.11, 0.82, Vector3(0.0, 0.05, -0.04), Color(0.88, 0.22, 0.22))
			scr.rotation_degrees = Vector3(0.0, 0.0, 48.0)
			var lring := _add_acc_torus(back_root, 0.36, 0.41, Vector3(0.0, 0.06, -0.14), color, true)
			lring.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	elif accessory_id == CharacterStyleData.AccessoryId.WIND_KATANA:
		# One Piece Zoro 3-Sword Style (Santoryu): Twin hand katanas + 3rd Wado katana gripped in mouth + emerald demon aura!
		var bmat := StandardMaterial3D.new()
		bmat.albedo_color = Color(0.88, 1.0, 0.94)
		bmat.metallic = 0.88
		bmat.roughness = 0.15
		bmat.emission_enabled = true
		bmat.emission = color
		bmat.emission_energy_multiplier = 1.6
		var tmat := StandardMaterial3D.new()
		tmat.albedo_color = Color(0.95, 0.80, 0.22)
		tmat.metallic = 0.75
		for hand in [left_hand_attach, right_hand_attach]:
			var kat_root := Node3D.new()
			var blade := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(0.045, 0.085, 1.65)
			blade.mesh = bm
			blade.position = Vector3(0.0, 0.02, 0.84)
			blade.material_override = bmat
			kat_root.add_child(blade)
			var tsuba := MeshInstance3D.new()
			var tm := CylinderMesh.new()
			tm.top_radius = 0.15
			tm.bottom_radius = 0.15
			tm.height = 0.045
			tsuba.mesh = tm
			tsuba.rotation_degrees = Vector3(90.0, 0.0, 0.0)
			tsuba.position = Vector3(0.0, 0.02, 0.05)
			tsuba.material_override = tmat
			kat_root.add_child(tsuba)
			hand.add_child(kat_root)
		if head_root:
			# Iconic 3rd sword gripped horizontally in mouth + green bandana!
			var bandana := MeshInstance3D.new()
			var bdm := BoxMesh.new()
			bdm.size = Vector3(0.61, 0.14, 0.58)
			bandana.mesh = bdm
			bandana.position = Vector3(0.0, 0.44, 0.0)
			var bdmat := StandardMaterial3D.new()
			bdmat.albedo_color = Color(0.08, 0.26, 0.16)
			bandana.material_override = bdmat
			head_root.add_child(bandana)

			var mouth_sword := MeshInstance3D.new()
			var msb := BoxMesh.new()
			msb.size = Vector3(1.55, 0.07, 0.045)
			mouth_sword.mesh = msb
			mouth_sword.position = Vector3(0.42, 0.14, 0.30)
			mouth_sword.material_override = bmat
			head_root.add_child(mouth_sword)
			var mouth_hilt := _add_acc_cylinder(head_root, 0.055, 0.055, 0.36, Vector3(-0.24, 0.14, 0.30), Color(0.96, 0.96, 0.98))
			mouth_hilt.rotation_degrees = Vector3(0.0, 0.0, 90.0)
		if back_root:
			var wring := _add_acc_torus(back_root, 0.40, 0.46, Vector3(0.0, 0.06, -0.10), color, true)
			wring.rotation_degrees = Vector3(82.0, 0.0, 0.0)
	elif accessory_id == CharacterStyleData.AccessoryId.RASENGAN_SCROLL:
		# Naruto Rasengan + Sage Scroll style: Swirling chakra orb in right hand + orange-black headband + giant Sage scroll on back!
		var orb := MeshInstance3D.new()
		var sp := SphereMesh.new()
		sp.radius = 0.27
		sp.height = 0.54
		orb.mesh = sp
		var rmat := StandardMaterial3D.new()
		rmat.albedo_color = Color(0.45, 0.90, 1.0, 0.92)
		rmat.emission_enabled = true
		rmat.emission = Color(0.28, 0.80, 1.0)
		rmat.emission_energy_multiplier = 3.4
		rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		orb.material_override = rmat
		right_hand_attach.add_child(orb)
		_add_acc_torus(right_hand_attach, 0.24, 0.31, Vector3.ZERO, Color(0.85, 0.98, 1.0), true)
		if head_root:
			var hb := MeshInstance3D.new()
			var hbm := BoxMesh.new()
			hbm.size = Vector3(0.62, 0.11, 0.58)
			hb.mesh = hbm
			hb.position = Vector3(0.0, 0.42, 0.0)
			var hbmat := StandardMaterial3D.new()
			hbmat.albedo_color = Color(0.96, 0.44, 0.10)
			hb.material_override = hbmat
			head_root.add_child(hb)
			var plate := MeshInstance3D.new()
			var pm := BoxMesh.new()
			pm.size = Vector3(0.28, 0.10, 0.05)
			plate.mesh = pm
			plate.position = Vector3(0.0, 0.42, 0.29)
			var pmat := StandardMaterial3D.new()
			pmat.albedo_color = Color(0.86, 0.92, 0.98)
			pmat.metallic = 0.92
			pmat.roughness = 0.16
			plate.material_override = pmat
			head_root.add_child(plate)
		if back_root:
			var sage_scr := _add_acc_cylinder(back_root, 0.15, 0.15, 0.95, Vector3(0.0, 0.08, -0.06), Color(0.90, 0.18, 0.14))
			sage_scr.rotation_degrees = Vector3(0.0, 0.0, 75.0)
			var sring := _add_acc_torus(back_root, 0.38, 0.44, Vector3(0.0, 0.08, -0.14), Color(1.0, 0.58, 0.12), true)
			sring.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	elif accessory_id == CharacterStyleData.AccessoryId.RUBBER_FIST:
		# One Piece Straw-Hat Pirate style: Iconic Straw Hat with red band + Haki crimson-black fists + Gear steam halo!
		for hand in [left_hand_attach, right_hand_attach]:
			var wrist := _add_acc_torus(hand, 0.09, 0.125, Vector3(0.0, 0.04, 0.0), Color(0.88, 0.18, 0.22), true)
			wrist.rotation_degrees = Vector3(90.0, 0.0, 0.0)
			var fist := MeshInstance3D.new()
			var sp := SphereMesh.new()
			sp.radius = 0.195
			sp.height = 0.40
			fist.mesh = sp
			var mat := StandardMaterial3D.new()
			mat.albedo_color = Color(0.14, 0.06, 0.08)
			mat.metallic = 0.45
			mat.roughness = 0.22
			mat.emission_enabled = true
			mat.emission = color
			mat.emission_energy_multiplier = 1.9
			fist.material_override = mat
			hand.add_child(fist)
		if head_root:
			# Straw Hat brim + golden dome + crimson ribbon band!
			_add_acc_cylinder(head_root, 0.62, 0.64, 0.045, Vector3(0.0, 0.55, 0.0), Color(0.96, 0.82, 0.32))
			var dome := MeshInstance3D.new()
			var dmesh := SphereMesh.new()
			dmesh.radius = 0.34
			dmesh.height = 0.46
			dome.mesh = dmesh
			dome.position = Vector3(0.0, 0.62, 0.0)
			var dmat := StandardMaterial3D.new()
			dmat.albedo_color = Color(0.95, 0.80, 0.28)
			dmat.roughness = 0.65
			dome.material_override = dmat
			head_root.add_child(dome)
			_add_acc_torus(head_root, 0.30, 0.36, Vector3(0.0, 0.58, 0.0), Color(0.92, 0.12, 0.16), false)
		if back_root:
			# Gear 2 / Gear 4 floating crimson-white Haki ring!
			var hring := _add_acc_torus(back_root, 0.38, 0.44, Vector3(0.0, 0.08, -0.10), Color(1.0, 0.32, 0.28), true)
			hring.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	elif accessory_id == CharacterStyleData.AccessoryId.ADMIRAL_MAGMA:
		# One Piece Marine Admiral Akainu: Justice Coat + Marine Cap + Molten Magma Shader Fists!
		var magma_mat := VfxHelper._make_element_mat(Color(1.0, 0.24, 0.03), Color(0.09, 0.03, 0.03), 4.0, 0.08, 4.2, 0.98)
		for hand in [left_hand_attach, right_hand_attach]:
			var bracer := MeshInstance3D.new()
			var bcm := CylinderMesh.new()
			bcm.top_radius = 0.115
			bcm.bottom_radius = 0.105
			bcm.height = 0.14
			bracer.mesh = bcm
			bracer.position = Vector3(0.0, 0.05, 0.0)
			var brm := StandardMaterial3D.new()
			brm.albedo_color = Color(0.14, 0.06, 0.05)
			bracer.material_override = brm
			hand.add_child(bracer)

			var fist := MeshInstance3D.new()
			var sp := SphereMesh.new()
			sp.radius = 0.195
			sp.height = 0.40
			fist.mesh = sp
			fist.material_override = magma_mat
			hand.add_child(fist)
		if head_root:
			# White Marine Admiral Cap with visor brim & red trim
			_add_acc_cylinder(head_root, 0.34, 0.33, 0.19, Vector3(0.0, 0.56, 0.0), Color(0.96, 0.97, 1.0))
			_add_acc_torus(head_root, 0.29, 0.34, Vector3(0.0, 0.49, 0.0), Color(0.88, 0.14, 0.12), false)
			var brim := MeshInstance3D.new()
			var bbm := BoxMesh.new()
			bbm.size = Vector3(0.46, 0.04, 0.26)
			brim.mesh = bbm
			brim.position = Vector3(0.0, 0.48, 0.27)
			brim.rotation_degrees = Vector3(12.0, 0.0, 0.0)
			var bmat := StandardMaterial3D.new()
			bmat.albedo_color = Color(0.10, 0.12, 0.18)
			brim.material_override = bmat
			head_root.add_child(brim)
		if back_root:
			_add_admiral_coat(back_root, Color(0.92, 0.16, 0.12))
			var mring := _add_acc_torus(back_root, 0.40, 0.46, Vector3(0.0, 0.06, -0.18), Color(1.0, 0.26, 0.04), true)
			mring.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	elif accessory_id == CharacterStyleData.AccessoryId.ADMIRAL_ICE:
		# One Piece Marine Admiral Aokiji: Justice Coat + Sleep Mask + Faceted Ice Crystal Fists!
		var ice_mat := VfxHelper._make_element_mat(Color(0.62, 0.96, 1.0), Color(0.10, 0.42, 0.72), 2.8, 0.02, 1.4, 0.84)
		for hand in [left_hand_attach, right_hand_attach]:
			var fist := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 0.08
			cm.bottom_radius = 0.25
			cm.height = 0.50
			cm.radial_segments = 6
			fist.mesh = cm
			fist.rotation_degrees = Vector3(86.0, 0.0, 0.0)
			fist.position = Vector3(0.0, 0.0, 0.14)
			fist.material_override = ice_mat
			hand.add_child(fist)
		if head_root:
			# Iconic Forehead Sleep Mask
			var strap := MeshInstance3D.new()
			var sm := BoxMesh.new()
			sm.size = Vector3(0.62, 0.10, 0.58)
			strap.mesh = sm
			strap.position = Vector3(0.0, 0.45, 0.0)
			var stmat := StandardMaterial3D.new()
			stmat.albedo_color = Color(0.10, 0.26, 0.34)
			strap.material_override = stmat
			head_root.add_child(strap)
			var mask := MeshInstance3D.new()
			var mm := BoxMesh.new()
			mm.size = Vector3(0.42, 0.16, 0.08)
			mask.mesh = mm
			mask.position = Vector3(0.0, 0.46, 0.30)
			var mmat := StandardMaterial3D.new()
			mmat.albedo_color = Color(0.24, 0.80, 0.88)
			mask.material_override = mmat
			head_root.add_child(mask)
		if back_root:
			_add_admiral_coat(back_root, Color(0.24, 0.74, 0.96))
			var iring := _add_acc_torus(back_root, 0.40, 0.46, Vector3(0.0, 0.06, -0.18), Color(0.45, 0.95, 1.0), true)
			iring.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	elif accessory_id == CharacterStyleData.AccessoryId.ADMIRAL_LIGHT:
		# One Piece Marine Admiral Kizaru: Justice Coat + Gold Sunglasses + Ama-no-Murakumo Light Sword!
		var lmat := StandardMaterial3D.new()
		lmat.albedo_color = Color(1.0, 0.96, 0.55)
		lmat.emission_enabled = true
		lmat.emission = Color(1.0, 0.88, 0.16)
		lmat.emission_energy_multiplier = 3.2
		var sword_root := Node3D.new()
		var s_blade := MeshInstance3D.new()
		var sbm := BoxMesh.new()
		sbm.size = Vector3(0.065, 0.11, 1.65)
		s_blade.mesh = sbm
		s_blade.position = Vector3(0.0, 0.02, 0.84)
		s_blade.material_override = lmat
		sword_root.add_child(s_blade)
		var s_guard := MeshInstance3D.new()
		var sgm := BoxMesh.new()
		sgm.size = Vector3(0.32, 0.08, 0.08)
		s_guard.mesh = sgm
		s_guard.position = Vector3(0.0, 0.02, 0.06)
		s_guard.material_override = lmat
		sword_root.add_child(s_guard)
		right_hand_attach.add_child(sword_root)
		var l_orb := MeshInstance3D.new()
		var lsp := SphereMesh.new()
		lsp.radius = 0.21
		lsp.height = 0.42
		l_orb.mesh = lsp
		l_orb.material_override = lmat
		left_hand_attach.add_child(l_orb)
		if head_root:
			# Iconic Amber-Gold Sunglasses
			var glasses := MeshInstance3D.new()
			var gm := BoxMesh.new()
			gm.size = Vector3(0.46, 0.11, 0.06)
			glasses.mesh = gm
			glasses.position = Vector3(0.0, 0.27, 0.31)
			var gmat := StandardMaterial3D.new()
			gmat.albedo_color = Color(1.0, 0.72, 0.10)
			gmat.metallic = 0.65
			gmat.roughness = 0.15
			gmat.emission_enabled = true
			gmat.emission = Color(1.0, 0.78, 0.14)
			gmat.emission_energy_multiplier = 1.4
			glasses.material_override = gmat
			head_root.add_child(glasses)
		if back_root:
			_add_admiral_coat(back_root, Color(1.0, 0.84, 0.16))
			var pring := _add_acc_torus(back_root, 0.40, 0.46, Vector3(0.0, 0.06, -0.18), Color(1.0, 0.90, 0.20), true)
			pring.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	elif accessory_id == CharacterStyleData.AccessoryId.OP_LAW:
		# One Piece Trafalgar Law: White spotted fuzzy hat + giant nodachi Kikoku + glowing cyan ROOM ring!
		var kikoku_root := Node3D.new()
		var k_blade := MeshInstance3D.new()
		var kbm := BoxMesh.new()
		kbm.size = Vector3(0.055, 0.095, 2.05)
		k_blade.mesh = kbm
		k_blade.position = Vector3(0.0, 0.02, 1.02)
		var kbmat := StandardMaterial3D.new()
		kbmat.albedo_color = Color(0.24, 0.12, 0.36)
		kbmat.metallic = 0.82
		kbmat.roughness = 0.20
		kbmat.emission_enabled = true
		kbmat.emission = Color(0.24, 0.90, 0.98)
		kbmat.emission_energy_multiplier = 0.85
		k_blade.material_override = kbmat
		kikoku_root.add_child(k_blade)
		var k_hilt := _add_acc_cylinder(kikoku_root, 0.042, 0.045, 0.44, Vector3(0.0, 0.02, -0.18), Color(0.22, 0.09, 0.28))
		k_hilt.rotation_degrees = Vector3(90.0, 0.0, 0.0)
		var fur_tsuba := _add_acc_torus(kikoku_root, 0.055, 0.17, Vector3(0.0, 0.02, 0.06), Color(0.96, 0.96, 0.98), false)
		fur_tsuba.rotation_degrees = Vector3(90.0, 0.0, 0.0)
		right_hand_attach.add_child(kikoku_root)

		# Left-hand cyan surgical ROOM aura sphere
		var room_orb := _add_acc_sphere(left_hand_attach, 0.16, Vector3.ZERO, Color(0.24, 0.92, 1.0, 0.82), true, 2.6)
		room_orb.scale = Vector3.ONE
		if head_root:
			# Iconic White Spotted Fuzzy Hat
			var hat_dome := _add_acc_sphere(head_root, 0.38, Vector3(0.0, 0.56, 0.0), Color(0.96, 0.96, 0.94), false)
			hat_dome.scale = Vector3(1.06, 0.72, 1.06)
			_add_acc_torus(head_root, 0.29, 0.40, Vector3(0.0, 0.46, 0.0), Color(0.97, 0.97, 0.95), false)
			for sp_pos in [
				Vector3(-0.22, 0.62, 0.24),
				Vector3(0.22, 0.60, 0.25),
				Vector3(-0.34, 0.54, -0.04),
				Vector3(0.34, 0.54, -0.06),
				Vector3(0.0, 0.72, -0.18),
			]:
				var spot := _add_acc_sphere(head_root, 0.085, sp_pos, Color(0.07, 0.07, 0.10), false)
				spot.scale = Vector3(1.1, 0.72, 1.1)
		if back_root:
			var room_ring := _add_acc_torus(back_root, 0.42, 0.48, Vector3(0.0, 0.06, -0.12), Color(0.24, 0.90, 0.98), true)
			room_ring.rotation_degrees = Vector3(90.0, 0.0, 0.0)
			var room_inner := _add_acc_torus(back_root, 0.25, 0.28, Vector3(0.0, 0.06, -0.13), Color(0.70, 0.98, 1.0), true)
			room_inner.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	elif accessory_id == CharacterStyleData.AccessoryId.OP_SHANKS:
		# One Piece Red-Haired Shanks: Black pirate captain cloak + sabre Gryphon + crimson-black Conqueror's Haki ring!
		var gryphon_root := Node3D.new()
		var g_blade := MeshInstance3D.new()
		var gbm := BoxMesh.new()
		gbm.size = Vector3(0.055, 0.105, 1.78)
		g_blade.mesh = gbm
		g_blade.position = Vector3(0.0, 0.02, 0.92)
		var gbmat := StandardMaterial3D.new()
		gbmat.albedo_color = Color(0.88, 0.90, 0.95)
		gbmat.metallic = 0.92
		gbmat.roughness = 0.14
		gbmat.emission_enabled = true
		gbmat.emission = Color(0.95, 0.12, 0.22)
		gbmat.emission_energy_multiplier = 1.45
		g_blade.material_override = gbmat
		gryphon_root.add_child(g_blade)
		var g_guard := _add_acc_torus(gryphon_root, 0.10, 0.145, Vector3(0.0, -0.02, 0.02), Color(1.0, 0.80, 0.20), false)
		g_guard.rotation_degrees = Vector3(0.0, 0.0, 90.0)
		var g_hilt := _add_acc_cylinder(gryphon_root, 0.042, 0.046, 0.30, Vector3(0.0, 0.02, -0.08), Color(0.08, 0.32, 0.22))
		g_hilt.rotation_degrees = Vector3(90.0, 0.0, 0.0)
		_add_acc_sphere(gryphon_root, 0.065, Vector3(0.0, 0.02, -0.24), Color(1.0, 0.80, 0.20), false)
		right_hand_attach.add_child(gryphon_root)
		if head_root:
			# Iconic Crimson-Red Swept Emperor Hair Spikes
			for sp_def in [
				[Vector3(-0.18, 0.56, 0.14), Vector3(26.0, 0.0, 28.0)],
				[Vector3(0.0, 0.60, 0.16), Vector3(32.0, 0.0, 0.0)],
				[Vector3(0.18, 0.56, 0.14), Vector3(26.0, 0.0, -28.0)],
				[Vector3(0.0, 0.52, -0.26), Vector3(-40.0, 0.0, 0.0)],
			]:
				var spike := _add_acc_cylinder(head_root, 0.015, 0.11, 0.30, sp_def[0], Color(0.78, 0.10, 0.15))
				spike.rotation_degrees = sp_def[1]
		if back_root:
			# Black billowing pirate captain cloak + upturned collar
			var cloak := _add_acc_box(back_root, Vector3(0.84, 0.96, 0.07), Vector3(0.0, -0.16, -0.06), Color(0.06, 0.06, 0.09), false)
			cloak.rotation_degrees = Vector3(16.0, 0.0, 0.0)
			_add_acc_box(back_root, Vector3(0.56, 0.18, 0.22), Vector3(0.0, 0.28, 0.06), Color(0.08, 0.08, 0.12), false)
			for side in [-1.0, 1.0]:
				var flap := _add_acc_box(back_root, Vector3(0.24, 0.86, 0.06), Vector3(side * 0.44, -0.14, -0.02), Color(0.07, 0.06, 0.10), false)
				flap.rotation_degrees = Vector3(18.0, -side * 22.0, side * 8.0)
			# Crimson-black Conqueror's Haki double aura ring
			var haki_outer := _add_acc_torus(back_root, 0.44, 0.50, Vector3(0.0, 0.06, -0.16), Color(0.96, 0.10, 0.22), true)
			haki_outer.rotation_degrees = Vector3(90.0, 0.0, 0.0)
			var haki_ink := _add_acc_torus(back_root, 0.36, 0.42, Vector3(0.0, 0.06, -0.15), Color(0.04, 0.02, 0.04), false)
			haki_ink.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	elif accessory_id == CharacterStyleData.AccessoryId.NARUTO_ITACHI:
		# Naruto Uchiha Itachi: High-collared Akatsuki cloak + Mangekyo Sharingan eye-band + orange Susanoo rib halo!
		for hand in [left_hand_attach, right_hand_attach]:
			_add_acc_sphere(hand, 0.20, Vector3.ZERO, Color(1.0, 0.38, 0.08, 0.88), true, 2.8)
		if head_root:
			# Rogue Konoha forehead protector + glowing crimson Mangekyo Sharingan eye-band!
			_add_acc_box(head_root, Vector3(0.62, 0.10, 0.58), Vector3(0.0, 0.43, 0.0), Color(0.08, 0.09, 0.13), false)
			_add_acc_box(head_root, Vector3(0.28, 0.09, 0.05), Vector3(0.0, 0.43, 0.29), Color(0.84, 0.88, 0.94), false, 0.0, 0.88)
			_add_acc_box(head_root, Vector3(0.26, 0.018, 0.06), Vector3(0.0, 0.43, 0.305), Color(0.05, 0.05, 0.07), false)
			_add_acc_box(head_root, Vector3(0.46, 0.095, 0.055), Vector3(0.0, 0.27, 0.302), Color(0.07, 0.03, 0.04), false)
			for sx in [-0.11, 0.11]:
				_add_acc_sphere(head_root, 0.052, Vector3(sx, 0.27, 0.32), Color(1.0, 0.08, 0.12), true, 3.8)
		if back_root:
			_add_akatsuki_cloak(back_root)
			var susanoo_ring := _add_acc_torus(back_root, 0.45, 0.52, Vector3(0.0, 0.08, -0.16), Color(1.0, 0.42, 0.08), true)
			susanoo_ring.rotation_degrees = Vector3(90.0, 0.0, 0.0)
			for side in [-1.0, 1.0]:
				for r_i in 2:
					var rib := _add_acc_box(back_root, Vector3(0.10, 0.07, 0.44), Vector3(side * 0.44, 0.16 - float(r_i) * 0.22, -0.02), Color(1.0, 0.44, 0.08), true, 2.6)
					rib.rotation_degrees = Vector3(0.0, side * 24.0, side * 14.0)
	elif accessory_id == CharacterStyleData.AccessoryId.NARUTO_PAIN:
		# Naruto Pain (Deva Path): Akatsuki high collar cloak + purple Rinnegan halo rings + twin dark Chakra Receiver rods!
		for hand in [left_hand_attach, right_hand_attach]:
			var rod := _add_acc_cylinder(hand, 0.024, 0.042, 1.48, Vector3(0.0, 0.02, 0.66), Color(0.08, 0.06, 0.12))
			rod.rotation_degrees = Vector3(90.0, 0.0, 0.0)
			var rmat := StandardMaterial3D.new()
			rmat.albedo_color = Color(0.08, 0.06, 0.12)
			rmat.metallic = 0.86
			rmat.roughness = 0.22
			rmat.emission_enabled = true
			rmat.emission = Color(0.68, 0.35, 1.0)
			rmat.emission_energy_multiplier = 1.15
			rod.material_override = rmat
		if head_root:
			_add_acc_box(head_root, Vector3(0.62, 0.10, 0.58), Vector3(0.0, 0.43, 0.0), Color(0.08, 0.09, 0.13), false)
			_add_acc_box(head_root, Vector3(0.28, 0.09, 0.05), Vector3(0.0, 0.43, 0.29), Color(0.84, 0.88, 0.94), false, 0.0, 0.88)
			_add_acc_box(head_root, Vector3(0.26, 0.018, 0.06), Vector3(0.0, 0.43, 0.305), Color(0.05, 0.05, 0.07), false)
			for sx in [-0.11, 0.11]:
				_add_acc_sphere(head_root, 0.052, Vector3(sx, 0.27, 0.315), Color(0.76, 0.52, 1.0), true, 3.2)
			var p_spike := _add_acc_cylinder(head_root, 0.015, 0.12, 0.28, Vector3(0.0, 0.60, 0.02), Color(0.95, 0.45, 0.14))
			p_spike.rotation_degrees = Vector3(12.0, 0.0, 0.0)
		if back_root:
			_add_akatsuki_cloak(back_root)
			var rin_out := _add_acc_torus(back_root, 0.48, 0.53, Vector3(0.0, 0.08, -0.17), Color(0.68, 0.38, 1.0), true)
			rin_out.rotation_degrees = Vector3(90.0, 0.0, 0.0)
			var rin_mid := _add_acc_torus(back_root, 0.32, 0.36, Vector3(0.0, 0.08, -0.17), Color(0.82, 0.62, 1.0), true)
			rin_mid.rotation_degrees = Vector3(90.0, 0.0, 0.0)
			var rin_in := _add_acc_torus(back_root, 0.17, 0.20, Vector3(0.0, 0.08, -0.17), Color(0.55, 0.25, 0.95), true)
			rin_in.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	elif accessory_id == CharacterStyleData.AccessoryId.LOL_YASUO:
		# LoL Yasuo: Iconic high dark ponytail/topknot + blue Ionian left shoulder armor + long curved steel katana + swirling cyan wind halo!
		var yas_root := Node3D.new()
		var y_blade := _add_acc_box(yas_root, Vector3(0.042, 0.085, 1.85), Vector3(0.0, 0.02, 0.94), Color(0.86, 0.96, 1.0), true, 1.35, 0.92)
		y_blade.scale = Vector3.ONE
		var y_tip := _add_acc_box(yas_root, Vector3(0.036, 0.072, 0.40), Vector3(0.0, 0.05, 1.98), Color(0.92, 0.98, 1.0), true, 1.6, 0.94)
		y_tip.rotation_degrees = Vector3(-9.0, 0.0, 0.0)
		var y_guard := _add_acc_cylinder(yas_root, 0.13, 0.13, 0.045, Vector3(0.0, 0.02, 0.05), Color(0.82, 0.64, 0.24))
		y_guard.rotation_degrees = Vector3(90.0, 0.0, 0.0)
		var y_hilt := _add_acc_cylinder(yas_root, 0.038, 0.040, 0.34, Vector3(0.0, 0.02, -0.13), Color(0.10, 0.24, 0.52))
		y_hilt.rotation_degrees = Vector3(90.0, 0.0, 0.0)
		right_hand_attach.add_child(yas_root)
		if head_root:
			# Iconic High Dark Spiky Ponytail / Topknot
			_add_acc_torus(head_root, 0.08, 0.13, Vector3(0.0, 0.56, -0.18), Color(0.76, 0.80, 0.88), false)
			var topknot := _add_acc_cylinder(head_root, 0.03, 0.13, 0.66, Vector3(0.0, 0.68, -0.34), Color(0.10, 0.12, 0.18))
			topknot.rotation_degrees = Vector3(52.0, 0.0, 0.0)
			var tail2 := _add_acc_cylinder(head_root, 0.02, 0.09, 0.44, Vector3(0.0, 0.54, -0.44), Color(0.08, 0.10, 0.16))
			tail2.rotation_degrees = Vector3(74.0, 0.0, 0.0)
		if back_root:
			# Blue Ionian Left Shoulder Armor Pauldrons
			var pauldron1 := _add_acc_box(back_root, Vector3(0.32, 0.15, 0.30), Vector3(-0.42, 0.24, 0.20), Color(0.14, 0.36, 0.78), false, 0.0, 0.68)
			pauldron1.rotation_degrees = Vector3(0.0, 0.0, 24.0)
			var pauldron2 := _add_acc_box(back_root, Vector3(0.28, 0.11, 0.26), Vector3(-0.48, 0.12, 0.20), Color(0.20, 0.46, 0.88), false, 0.0, 0.68)
			pauldron2.rotation_degrees = Vector3(0.0, 0.0, 34.0)
			# Swirling Cyan Wind Halo
			var wind_r1 := _add_acc_torus(back_root, 0.42, 0.47, Vector3(0.0, 0.08, -0.14), Color(0.22, 0.90, 1.0), true)
			wind_r1.rotation_degrees = Vector3(80.0, 12.0, 0.0)
			var wind_r2 := _add_acc_torus(back_root, 0.29, 0.33, Vector3(0.0, 0.08, -0.14), Color(0.65, 0.98, 1.0), true)
			wind_r2.rotation_degrees = Vector3(102.0, -16.0, 0.0)
	elif accessory_id == CharacterStyleData.AccessoryId.LOL_LEESIN:
		# LoL Lee Sin: Red cloth blindfold + glowing golden-orange Dragon Chi linen hand wraps + golden prayer bead collar!
		for hand in [left_hand_attach, right_hand_attach]:
			var wrap := _add_acc_cylinder(hand, 0.14, 0.15, 0.22, Vector3(0.0, 0.04, 0.0), Color(0.95, 0.88, 0.72))
			wrap.rotation_degrees = Vector3(0.0, 0.0, 0.0)
			_add_acc_sphere(hand, 0.23, Vector3.ZERO, Color(1.0, 0.50, 0.10, 0.88), true, 2.7)
		if head_root:
			# Iconic Red Cloth Blindfold + flowing tail ribbons
			_add_acc_box(head_root, Vector3(0.64, 0.13, 0.60), Vector3(0.0, 0.28, 0.02), Color(0.86, 0.12, 0.12), false)
			for side in [-1.0, 1.0]:
				var rib := _add_acc_box(head_root, Vector3(0.08, 0.03, 0.44), Vector3(side * 0.07, 0.25, -0.44), Color(0.88, 0.14, 0.14), false)
				rib.rotation_degrees = Vector3(-16.0, side * 12.0, 0.0)
		if back_root:
			# Golden Prayer Bead Collar around neck/shoulders + Dragon Chi Halo
			for b_i in 8:
				var ang := (TAU / 8.0) * float(b_i)
				_add_acc_sphere(back_root, 0.055, Vector3(cos(ang) * 0.26, 0.24, 0.22 + sin(ang) * 0.24), Color(1.0, 0.78, 0.18), true, 1.2)
			var chi_ring := _add_acc_torus(back_root, 0.38, 0.44, Vector3(0.0, 0.06, -0.12), Color(1.0, 0.46, 0.10), true)
			chi_ring.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	elif accessory_id == CharacterStyleData.AccessoryId.LOL_ZED:
		# LoL Zed: Dark armored ninja helmet with glowing red visor + twin forearm wrist-blades + giant back X-shuriken!
		for hand in [left_hand_attach, right_hand_attach]:
			var claw_root := Node3D.new()
			_add_acc_box(claw_root, Vector3(0.22, 0.16, 0.24), Vector3(0.0, 0.0, 0.04), Color(0.14, 0.13, 0.18), false, 0.0, 0.85)
			for sx in [-0.065, 0.065]:
				_add_acc_box(claw_root, Vector3(0.04, 0.08, 0.88), Vector3(sx, 0.0, 0.44), Color(0.18, 0.10, 0.18), true, 2.2, 0.88, Color(0.92, 0.14, 0.46))
			hand.add_child(claw_root)
		if head_root:
			var helm := _add_acc_sphere(head_root, 0.35, Vector3(0.0, 0.34, -0.01), Color(0.11, 0.12, 0.17), false, 0.0, 0.85)
			helm.scale = Vector3(1.04, 0.90, 1.06)
			_add_acc_box(head_root, Vector3(0.42, 0.12, 0.16), Vector3(0.0, 0.46, 0.24), Color(0.16, 0.17, 0.22), false, 0.0, 0.88)
			_add_acc_box(head_root, Vector3(0.44, 0.075, 0.07), Vector3(0.0, 0.27, 0.31), Color(1.0, 0.10, 0.24), true, 3.8)
		if back_root:
			# Giant Back X-Shuriken
			for ang_z in [45.0, -45.0]:
				var s_arm := _add_acc_box(back_root, Vector3(1.18, 0.16, 0.06), Vector3(0.0, 0.06, -0.08), Color(0.14, 0.14, 0.20), true, 1.5, 0.88, Color(0.92, 0.14, 0.46))
				s_arm.rotation_degrees = Vector3(0.0, 0.0, ang_z)
			var z_core := _add_acc_torus(back_root, 0.14, 0.21, Vector3(0.0, 0.06, -0.08), Color(0.96, 0.16, 0.50), true)
			z_core.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	elif accessory_id == CharacterStyleData.AccessoryId.LOL_LUX:
		# LoL Lux: Golden Demacian tiara/crown + twin blonde ribbon accents + white-gold Light Staff topped with glowing prismatic star crystal!
		var staff_root := Node3D.new()
		var s_shaft := _add_acc_cylinder(staff_root, 0.036, 0.042, 1.85, Vector3(0.0, 0.02, 0.72), Color(0.96, 0.96, 1.0))
		s_shaft.rotation_degrees = Vector3(86.0, 0.0, 0.0)
		var s_collar := _add_acc_torus(staff_root, 0.11, 0.15, Vector3(0.0, 0.08, 1.54), Color(1.0, 0.84, 0.22), true)
		s_collar.rotation_degrees = Vector3(90.0, 0.0, 0.0)
		var star1 := _add_acc_box(staff_root, Vector3(0.20, 0.20, 0.20), Vector3(0.0, 0.09, 1.66), Color(1.0, 0.96, 0.55), true, 3.8)
		star1.rotation_degrees = Vector3(45.0, 45.0, 0.0)
		var star2 := _add_acc_box(staff_root, Vector3(0.18, 0.18, 0.18), Vector3(0.0, 0.09, 1.66), Color(0.92, 0.98, 1.0), true, 3.6)
		star2.rotation_degrees = Vector3(0.0, 45.0, 45.0)
		right_hand_attach.add_child(staff_root)
		if head_root:
			# Golden Demacian Tiara / Crown + Twin Blonde Ribbon Accents
			_add_acc_torus(head_root, 0.29, 0.35, Vector3(0.0, 0.46, 0.02), Color(1.0, 0.84, 0.24), true)
			var crest := _add_acc_box(head_root, Vector3(0.15, 0.18, 0.06), Vector3(0.0, 0.54, 0.30), Color(1.0, 0.94, 0.48), true, 3.0)
			crest.rotation_degrees = Vector3(0.0, 0.0, 45.0)
			for side in [-1.0, 1.0]:
				var ribbon := _add_acc_cylinder(head_root, 0.04, 0.085, 0.42, Vector3(side * 0.32, 0.32, -0.08), Color(1.0, 0.86, 0.36))
				ribbon.rotation_degrees = Vector3(14.0, 0.0, -side * 22.0)
		if back_root:
			var lux_ring := _add_acc_torus(back_root, 0.38, 0.43, Vector3(0.0, 0.08, -0.12), Color(1.0, 0.92, 0.38), true)
			lux_ring.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	elif accessory_id == CharacterStyleData.AccessoryId.OP_KAIDO:
		# One Piece Emperor Kaido: Massive Spiked Kanabo (Hassaikai) + Curved Bull Horns + Dark Feathered Cloak + Flame Cloud!
		var kanabo_root := Node3D.new()
		var shaft := _add_acc_cylinder(kanabo_root, 0.075, 0.052, 1.55, Vector3(0.0, 0.02, 0.72), Color(0.14, 0.12, 0.18))
		shaft.rotation_degrees = Vector3(90.0, 0.0, 0.0)
		var club := _add_acc_cylinder(kanabo_root, 0.145, 0.085, 1.05, Vector3(0.0, 0.02, 1.12), Color(0.10, 0.08, 0.16))
		club.rotation_degrees = Vector3(90.0, 0.0, 0.0)
		var haki_band := _add_acc_torus(kanabo_root, 0.12, 0.165, Vector3(0.0, 0.02, 1.18), Color(0.68, 0.22, 1.0), true)
		for sp_i in 6:
			var ang := float(sp_i) * TAU / 6.0
			_add_acc_box(kanabo_root, Vector3(0.06, 0.06, 0.11), Vector3(cos(ang) * 0.14, 0.02 + sin(ang) * 0.14, 1.08 + float(sp_i % 2) * 0.26), Color(0.86, 0.88, 0.96), true, 1.6)
		right_hand_attach.add_child(kanabo_root)

		var l_bracer := _add_acc_cylinder(left_hand_attach, 0.105, 0.095, 0.16, Vector3(0.0, 0.05, 0.0), Color(0.16, 0.12, 0.22))
		l_bracer.rotation_degrees = Vector3(0.0, 0.0, 0.0)
		if head_root:
			for side in [-1.0, 1.0]:
				var h_base := _add_acc_cylinder(head_root, 0.032, 0.082, 0.34, Vector3(side * 0.26, 0.56, 0.02), Color(0.86, 0.82, 0.72))
				h_base.rotation_degrees = Vector3(-8.0, 0.0, -side * 42.0)
				var h_tip := _add_acc_cylinder(head_root, 0.012, 0.032, 0.24, Vector3(side * 0.38, 0.72, 0.06), Color(0.18, 0.16, 0.22))
				h_tip.rotation_degrees = Vector3(10.0, 0.0, -side * 14.0)
		if back_root:
			var cape := _add_acc_box(back_root, Vector3(0.92, 1.02, 0.10), Vector3(0.0, -0.14, -0.08), Color(0.16, 0.10, 0.24), false)
			cape.rotation_degrees = Vector3(14.0, 0.0, 0.0)
			for side in [-1.0, 1.0]:
				_add_acc_sphere(back_root, 0.15, Vector3(side * 0.34, 0.24, -0.02), Color(0.12, 0.08, 0.18), false)
			var k_ring := _add_acc_torus(back_root, 0.42, 0.48, Vector3(0.0, 0.08, -0.18), Color(0.68, 0.22, 1.0), true)
			k_ring.rotation_degrees = Vector3(90.0, 0.0, 0.0)

func _add_akatsuki_cloak(back_root: Node3D) -> void:
	# Iconic High-Collared Black Akatsuki Cloak with Crimson Cloud Trim!
	var cloak := _add_acc_box(back_root, Vector3(0.82, 0.96, 0.08), Vector3(0.0, -0.16, -0.06), Color(0.06, 0.06, 0.09), false)
	cloak.rotation_degrees = Vector3(13.0, 0.0, 0.0)
	# High standing collar + crimson inner lining
	_add_acc_box(back_root, Vector3(0.58, 0.24, 0.24), Vector3(0.0, 0.30, 0.06), Color(0.07, 0.07, 0.10), false)
	_add_acc_box(back_root, Vector3(0.50, 0.20, 0.18), Vector3(0.0, 0.30, 0.09), Color(0.85, 0.10, 0.14), true, 1.2)
	# Crimson cloud emblems on back
	for cpos in [Vector3(-0.18, 0.02, -0.105), Vector3(0.18, -0.20, -0.135), Vector3(-0.12, -0.40, -0.165)]:
		var cloud := _add_acc_box(back_root, Vector3(0.20, 0.11, 0.03), cpos, Color(0.92, 0.10, 0.14), true, 1.5)
		cloud.rotation_degrees = Vector3(13.0, 0.0, 0.0)

func _add_acc_box(parent: Node3D, sz: Vector3, pos: Vector3, col: Color, emissive: bool, energy: float = 2.2, metallic_val: float = 0.0, emit_col: Color = Color(-1.0, 0.0, 0.0)) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.position = pos
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.metallic = metallic_val
	m.roughness = 0.25 if metallic_val > 0.4 else 0.55
	if emissive:
		m.emission_enabled = true
		m.emission = col if emit_col.r < 0.0 else emit_col
		m.emission_energy_multiplier = energy
	mi.material_override = m
	parent.add_child(mi)
	return mi

func _add_acc_sphere(parent: Node3D, rad: float, pos: Vector3, col: Color, emissive: bool, energy: float = 2.2, metallic_val: float = 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = rad
	sm.height = rad * 2.0
	mi.mesh = sm
	mi.position = pos
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.metallic = metallic_val
	m.roughness = 0.24 if metallic_val > 0.4 else 0.55
	if col.a < 0.99:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if emissive:
		m.emission_enabled = true
		m.emission = Color(col.r, col.g, col.b)
		m.emission_energy_multiplier = energy
	mi.material_override = m
	parent.add_child(mi)
	return mi

func _add_admiral_coat(back_root: Node3D, accent_col: Color) -> void:
	# White Marine Justice Coat draped across shoulders + twin golden epaulets!
	var coat_mat := StandardMaterial3D.new()
	coat_mat.albedo_color = Color(0.96, 0.97, 0.99)
	coat_mat.roughness = 0.62
	var cape := MeshInstance3D.new()
	var cbm := BoxMesh.new()
	cbm.size = Vector3(0.76, 0.88, 0.07)
	cape.mesh = cbm
	cape.position = Vector3(0.0, -0.14, -0.06)
	cape.rotation_degrees = Vector3(13.0, 0.0, 0.0)
	cape.material_override = coat_mat
	back_root.add_child(cape)

	var stripe := MeshInstance3D.new()
	var sbm := BoxMesh.new()
	sbm.size = Vector3(0.18, 0.56, 0.085)
	stripe.mesh = sbm
	stripe.position = Vector3(0.0, -0.12, -0.065)
	stripe.rotation_degrees = Vector3(13.0, 0.0, 0.0)
	var smat := StandardMaterial3D.new()
	smat.albedo_color = accent_col
	smat.emission_enabled = true
	smat.emission = accent_col
	smat.emission_energy_multiplier = 1.1
	stripe.material_override = smat
	back_root.add_child(stripe)

	var gold_mat := StandardMaterial3D.new()
	gold_mat.albedo_color = Color(1.0, 0.82, 0.20)
	gold_mat.metallic = 0.78
	gold_mat.roughness = 0.24
	for sx in [-0.36, 0.36]:
		var ep := MeshInstance3D.new()
		var ebm := BoxMesh.new()
		ebm.size = Vector3(0.24, 0.09, 0.18)
		ep.mesh = ebm
		ep.position = Vector3(sx, 0.24, 0.16)
		ep.material_override = gold_mat
		back_root.add_child(ep)

func _add_acc_cylinder(parent: Node3D, top_r: float, bot_r: float, h: float, pos: Vector3, col: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = top_r
	cm.bottom_radius = bot_r
	cm.height = h
	mi.mesh = cm
	mi.position = pos
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = 0.55
	mi.material_override = m
	parent.add_child(mi)
	return mi

func _add_acc_torus(parent: Node3D, inner_r: float, outer_r: float, pos: Vector3, col: Color, emissive: bool) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = inner_r
	tm.outer_radius = outer_r
	mi.mesh = tm
	mi.position = pos
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	if emissive:
		m.emission_enabled = true
		m.emission = col
		m.emission_energy_multiplier = 2.2
	mi.material_override = m
	parent.add_child(mi)
	return mi

func _rebuild_held_item_visual() -> void:
	if not is_instance_valid(held_item_visual):
		if right_hand_attach == null or not is_instance_valid(right_hand_attach):
			return
		held_item_visual = Node3D.new()
		held_item_visual.name = "HeldItemVisual"
		right_hand_attach.add_child(held_item_visual)
	for c in held_item_visual.get_children():
		c.queue_free()
	if held_item_type == -1:
		return

	if held_item_type == FieldItem.ItemType.POWER_BAT:
		var bat := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.095
		cyl.bottom_radius = 0.055
		cyl.height = 1.15
		bat.mesh = cyl
		bat.rotation_degrees = Vector3(68.0, 0.0, 0.0)
		bat.position = Vector3(0.04, 0.0, 0.48)
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.56, 0.30, 0.12)
		bat.material_override = mat
		held_item_visual.add_child(bat)
	elif held_item_type == FieldItem.ItemType.BOMB:
		var bomb := MeshInstance3D.new()
		var sp := SphereMesh.new()
		sp.radius = 0.26
		sp.height = 0.52
		bomb.mesh = sp
		bomb.position = Vector3(0.0, 0.0, 0.28)
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.09, 0.09, 0.11)
		bomb.material_override = mat
		held_item_visual.add_child(bomb)

func reset_for_match(spawn_pos: Vector3, face_dir: Vector3) -> void:
	stocks = 3
	hp = max_hp
	mp = _get_start_mp()
	mp_noncombat_idle_sec = 0.0
	is_mp_decaying = false
	guard_hp = max_guard_hp
	if is_awakened:
		_end_awakening()
	awakening_used_this_round = false
	awakening_gauge = 100.0 if (training_infinite_mp and body_morph_id == "") else 0.0
	held_item_type = -1
	held_item_durability = 0
	_rebuild_held_item_visual()
	_clear_combat_timers()
	last_move_startup_f = 0
	last_move_recovery_f = 0
	is_dead_or_respawning = false
	invincible_timer = 0.0
	wakeup_invincible_timer = 0.0
	global_position = spawn_pos
	velocity = Vector3.ZERO
	knockback_vel = Vector3.ZERO
	facing_dir = face_dir.normalized() if face_dir.length_squared() > 0.001 else Vector3.FORWARD
	_update_visual_facing()
	reset_physics_interpolation()
	state = State.IDLE
	_reset_rig_neutral_pose()
	_set_invincible_visual(false)
	guard_shield.visible = false
	_update_guard_shield_visual()
	_hit_combo_count = 0
	_hit_combo_timer = 0.0
	combo_updated.emit(0, "")
	stats_changed.emit()

func respawn_at_center(spawn_pos: Vector3) -> void:
	hp = max_hp
	mp = _get_start_mp()
	mp_noncombat_idle_sec = 0.0
	is_mp_decaying = false
	guard_hp = max_guard_hp
	if is_awakened:
		_end_awakening()
	awakening_used_this_round = false
	held_item_type = -1
	held_item_durability = 0
	_rebuild_held_item_visual()
	_clear_combat_timers()
	is_dead_or_respawning = false
	invincible_timer = INVINCIBLE_DURATION
	wakeup_invincible_timer = 0.0
	global_position = spawn_pos
	velocity = Vector3.ZERO
	knockback_vel = Vector3.ZERO
	state = State.IDLE
	_reset_rig_neutral_pose()
	_set_invincible_visual(true)
	guard_shield.visible = false
	_update_guard_shield_visual()
	stats_changed.emit()

func _clear_combat_timers() -> void:
	cancel_emote(false)
	_state_timer = 0.0
	_hitstun_timer = 0.0
	_hitstop_timer = 0.0
	_hitstop_shake_amp = 0.0
	_hitstop_shake_axis = Vector3.RIGHT
	if visual_root:
		visual_root.position = Vector3.ZERO
	_clear_blade_trails()
	freeze_timer = 0.0
	if sd_rig:
		sd_rig.set_frozen(false)
	_is_guard_crushed = false
	_airborne_chase_grace_timer = 0.0
	_wakeup_roll_timer = 0.0
	_wakeup_roll_dir = Vector3.ZERO
	_guard_counter_timer = 0.0
	_air_dash_momentum = 1.0
	_dash_dust_timer = 0.0
	_dash_afterimage_timer = 0.0
	_dash_release_grace = 0.0
	_dash_turn_timer = 0.0
	_charge_elapsed = 0.0
	_charge_ready_pinged = false
	_airborne_time = 0.0
	_prev_frame_vy = 0.0
	_grabbed_target = null
	_pending_knockdown = false
	_pending_ground_bounce = false
	_ground_bounce_done = false
	_ground_bounce_vel_y = 9.4
	_clear_hit_state()
	_last_attacker = null
	_ukemi_timer = 0.0
	_down_otg_used = false
	_down_hit_recovery = false
	_grab_cooldown = 0.0
	_no_mp_feedback_cd = 0.0
	_mp_gained_this_move = false
	_awk_gained_this_move = false
	_last_mp_spent_amount = 0.0
	_last_mp_spent_move_elapsed = 0.0
	_wall_bounce_cd = 0.0
	_passthrough_lock_timer = 0.0
	_freeze_immunity_timer = 0.0
	_freeze_hit_count = 0
	_freeze_mash_cooldown = 0.0
	_freeze_immune_popup_cd = 0.0
	_last_freeze_mash_vec = Vector3.ZERO
	_last_ips_attacker_id = -1
	_last_ips_cast_seq = -1
	_reset_victim_combo_state()
	_combo_escape_cd = 0.0
	_vv_tap_timer = 0.0
	_vv_tap_armed = false
	_escape_pose_timer = 0.0
	combo_escapes_used = 0
	_reset_air_combo_tracking()
	_last_hit_was_guarded = false
	_jw_after_dx_timer = 0.0
	_jw_after_dc_pickup = false
	_jw_after_dc_timer = 0.0
	_jw_cmd_grab_bounced_timer = 0.0
	_is_chain_finisher_attack = false
	_queued_extra_c = false
	_queued_x_after_c = false
	_last_c_step_elapsed = 99.0
	_c_neutral_elapsed = 99.0
	_active_move = {}
	_attack_elapsed = 0.0
	_attack_phase = ""
	attack_phase_name = ""
	attack_phase_progress = 0.0
	_net_atk_prog = 0.0
	_net_phase_prog = 0.0
	_net_last_am = ""
	_puppet_swing_fx_done = false
	_real_stun_frames = 0
	hit_reaction_kind = ""
	active_rubber_stretch_len = 0.0
	active_rubber_limb = "right_arm"
	active_gear3_inflate = false
	active_gear2_steam = false
	active_zed_shadow_pos = Vector3.ZERO
	active_zed_shadow_facing = Vector3.FORWARD
	active_zed_shadow_timer = 0.0
	active_zed_shadow_attack_timer = 0.0
	active_law_room_pos = Vector3.ZERO
	active_law_room_radius = 5.2
	active_law_room_timer = 0.0
	active_leesin_mark_target_pos = Vector3.ZERO
	active_leesin_mark_timer = 0.0
	_law_room_vfx_cd = 0.0
	_zed_shadow_vfx_cd = 0.0
	_attack_hit_done = false
	_attack_landed_this_move = false
	_last_attack_target = null
	_combo_cancel_chain = false
	_multi_hit_stage = 0
	_special_mode = ""
	last_awakened_skill_event = {}
	_combo_step = 0
	_combo_kind = ""
	_combo_reset_timer = 0.0
	_buffered_input = ""
	_buffered_special_slot = ""
	_buffer_timer = 0.0
	_buffered_just_frame = false
	_queued_extra_c = false
	_queued_x_after_c = false
	_just_frame_hit_elapsed = -1.0
	_bounce_hit_landed_elapsed = -1.0
	_is_manual_v_air_chase = false
	_bounce_magnet_target = null
	_ultimate_chase_target = null
	_ultimate_surge_active = false
	_just_frame_armed = false
	_just_frame_hit_bonus_consumed = false
	_just_frame_cancel_grace = 0.0
	_air_weak_used = false
	_air_strong_used = false
	_air_special_used = false
	combo_dash_cancels_used = 0
	combo_total_damage = 0.0
	combo_just_count = 0
	last_just_frame_timer = 0.0
	mp_noncombat_idle_sec = 0.0
	is_mp_decaying = false
	_locked_aim_point = Vector3.ZERO
	_has_locked_aim_point = false
	_aim_manual_mode = false
	_yasuo_q_stacks = 0
	_yasuo_q_timer = 0.0
	sonic_mark_target = null
	sonic_mark_timer = 0.0
	_sonic_mark_vfx_cd = 0.0
	slow_timer = 0.0
	slow_mult = 1.0
	_slow_vfx_cd = 0.0
	_dragon_kick_bowling_timer = 0.0
	_dragon_kick_kicker = null
	_dragon_kick_hit_ids.clear()
	_chase_target = null
	_locked_proj_target = null
	_chase_window_timer = 0.0
	_chase_kind = ""
	_chase_step = 0
	_chase_elapsed = 0.0
	_victim_combo_hits = 0
	_victim_stun_accum = 0.0
	_victim_ips_kd_forced = false
	_state_stuck_timer = 0.0
	_last_watched_state = -1
	set_aim_visual(false)

func apply_hitstop(duration: float, shake_amp: float = 0.0, shake_axis: Vector3 = Vector3.RIGHT) -> void:
	if not is_finite(duration) or duration <= 0.0:
		return
	_hitstop_timer = minf(HITSTOP_MAX_CAP, maxf(_hitstop_timer, duration))
	if shake_amp > 0.0 and is_finite(shake_amp):
		_hitstop_shake_amp = maxf(_hitstop_shake_amp, shake_amp)
		var flat := Vector3(shake_axis.x, 0.0, shake_axis.z)
		if flat.length_squared() > 0.001:
			_hitstop_shake_axis = flat.normalized()
		elif shake_axis.length_squared() > 0.001:
			_hitstop_shake_axis = shake_axis.normalized()

func _accelerate_freeze_thaw(amount: float = FREEZE_MASH_REDUCTION) -> void:
	if freeze_timer <= 0.0 or _freeze_mash_cooldown > 0.0:
		return
	_freeze_mash_cooldown = 0.075
	freeze_timer = maxf(0.0, freeze_timer - amount)
	_hitstun_timer = minf(_hitstun_timer, freeze_timer)
	VfxHelper.spawn_hit_sparks(vfx_parent, global_position + Vector3(0.0, 0.95, 0.0), Color(0.68, 0.96, 1.0), 4, 1.5, 0.14)
	if freeze_timer <= 0.0:
		_freeze_hit_count = 0
		_freeze_immunity_timer = FREEZE_IMMUNITY_DURATION
		if sd_rig:
			sd_rig.set_frozen(false)
		VfxHelper.spawn_floating_text(vfx_parent, global_position + Vector3(0.0, 2.25, 0.0), "빙결 탈출! (면역 4s)", Color(0.62, 0.96, 1.0), 0.95)

func apply_freeze(duration: float = 1.15) -> void:
	if is_dead_or_respawning or is_invincible():
		return
	if _freeze_immunity_timer > 0.0:
		if _freeze_immune_popup_cd <= 0.0:
			_freeze_immune_popup_cd = 0.45
			VfxHelper.spawn_floating_text(vfx_parent, global_position + Vector3(0.0, 2.2, 0.0), "빙결 면역!", Color(0.65, 0.92, 1.0), 0.90)
		return
	var capped_dur := minf(duration, FREEZE_MAX_DURATION)
	freeze_timer = minf(FREEZE_MAX_DURATION, maxf(freeze_timer, capped_dur))
	_freeze_hit_count = 0
	state = State.STUNNED
	_hitstun_timer = minf(maxf(_hitstun_timer, capped_dur), FREEZE_MAX_DURATION)
	_pending_knockdown = false
	_is_guard_crushed = false
	velocity = Vector3.ZERO
	knockback_vel = Vector3.ZERO
	_active_move = {}
	_special_mode = ""
	guard_shield.visible = false
	if sd_rig:
		sd_rig.set_frozen(true)
	VfxHelper.spawn_ice_prison(vfx_parent, global_position, freeze_timer)
	VfxHelper.spawn_floating_text(vfx_parent, global_position + Vector3(0.0, 2.25, 0.0), "FREEZE!", Color(0.55, 0.96, 1.0), 1.15)
	SfxHelper.play(vfx_parent, "guard", -5.0, 1.65)

func apply_slow(duration: float = 3.0, mult: float = 0.6) -> void:
	if is_dead_or_respawning or is_invincible():
		return
	var had_slow := slow_timer > 0.0
	slow_timer = maxf(slow_timer, duration)
	var clamped := clampf(mult, 0.25, 1.0)
	slow_mult = minf(slow_mult, clamped) if had_slow else clamped
	_slow_vfx_cd = 0.0
	VfxHelper.spawn_shockwave_ring(vfx_parent, global_position + Vector3(0.0, 0.14, 0.0), Color(0.55, 0.92, 1.0), 0.25, 2.2, 0.22)
	VfxHelper.spawn_floating_text(vfx_parent, global_position + Vector3(0.0, 2.15, 0.0), "SLOW -%d%%!" % int(roundf((1.0 - slow_mult) * 100.0)), Color(0.58, 0.94, 1.0), 1.05)

func apply_sonic_mark(target: Node, duration: float = 4.0) -> void:
	var tf := target as FighterBase
	if tf == null or tf == self or tf.is_dead_or_respawning:
		return
	sonic_mark_target = tf
	sonic_mark_timer = maxf(0.0, duration)
	active_leesin_mark_timer = sonic_mark_timer
	active_leesin_mark_target_pos = tf.global_position
	_sonic_mark_vfx_cd = 0.0
	var mark_pos := tf.global_position + Vector3(0.0, 1.05, 0.0)
	VfxHelper.spawn_shockwave_ring(vfx_parent, mark_pos, Color(0.58, 0.95, 1.0), 0.30, 2.6, 0.26)
	VfxHelper.spawn_floating_text(vfx_parent, tf.global_position + Vector3(0.0, 2.35, 0.0), "음파 표식! (Z+C/Z+X 재입력)", Color(0.58, 0.96, 1.0), 1.25)

func _compute_current_attack_progress() -> Vector2:
	if state != State.ATTACK or _active_move.is_empty():
		return Vector2.ZERO
	var t := _get_attack_timings()
	var wind_t: float = t.x
	var act_t: float = t.y
	var rec_t: float = t.z
	var total_t: float = maxf(wind_t + act_t + rec_t, 0.01)
	var atk_prog := clampf(_attack_elapsed / total_t, 0.0, 1.0)
	var phase_prog := 0.0
	if _attack_phase == "windup":
		phase_prog = clampf(_attack_elapsed / maxf(wind_t, 0.01), 0.0, 1.0)
	elif _attack_phase == "active":
		phase_prog = clampf((_attack_elapsed - wind_t) / maxf(act_t, 0.01), 0.0, 1.0)
	else:
		phase_prog = clampf((_attack_elapsed - wind_t - act_t) / maxf(rec_t, 0.01), 0.0, 1.0)
	return Vector2(atk_prog, phase_prog)

func _find_style_move_by_id(am: String) -> Dictionary:
	if am == "" or style_cfg.is_empty():
		return {}
	for dyn_arr in [_get_c_combo_chain(), _get_x_combo_chain()]:
		for item in dyn_arr:
			if item is Dictionary and str((item as Dictionary).get("id", "")) == am:
				return (item as Dictionary).duplicate(false)
	for list_key in ["c_combo", "x_combo"]:
		var arr: Variant = style_cfg.get(list_key, [])
		if arr is Array:
			for item in (arr as Array):
				if item is Dictionary and str((item as Dictionary).get("id", "")) == am:
					return (item as Dictionary).duplicate(false)
	for single_key in ["cx_branch", "d_c", "dash_c", "d_x", "dash_x", "air_c", "air_x", "c_chase"]:
		var mv: Variant = style_cfg.get(single_key, null)
		if mv is Dictionary and str((mv as Dictionary).get("id", "")) == am:
			return (mv as Dictionary).duplicate(false)
	var sp_map: Variant = style_cfg.get("specials", {})
	if sp_map is Dictionary:
		for sv in (sp_map as Dictionary).values():
			if sv is Dictionary and str((sv as Dictionary).get("id", "")) == am:
				return (sv as Dictionary).duplicate(false)
	if body_morph_id != "":
		if am in ["air_c", "air_c2", "air_c_ext1", "air_c_ext2", "air_x_slam"]:
			return JUNGWON_PROFILE.get_jungwon_air_chain_move("air_c1" if am == "air_c" else am, body_weapon_id)
		if am == "jw_bal_blowback":
			return JUNGWON_PROFILE.get_jungwon_cx_after_dc_move(body_weapon_id)
		if am == "jw_heavy_cmd_grab":
			return JUNGWON_PROFILE.get_jungwon_heavy_cmd_grab_move(body_weapon_id, style_cfg.get("accent", Color.ORANGE) as Color)
		var jw_chg := JUNGWON_PROFILE.get_jungwon_charge_move(body_morph_id, body_weapon_id, false)
		if not jw_chg.is_empty() and str(jw_chg.get("id", "")) == am:
			return jw_chg
		var chg := BODY_MORPH.get_charge_move(body_morph_id, body_weapon_id)
		if not chg.is_empty() and str(chg.get("id", "")) == am:
			return chg
	return {}

func _restore_net_move_dict(am: String, ms: String, es: String, hz: String) -> Dictionary:
	if am == "":
		return {}
	var mv := _find_style_move_by_id(am)
	if mv.is_empty():
		mv = {"id": am}
	else:
		mv["id"] = am
	if ms != "":
		mv["motion_style"] = ms
	if es != "":
		mv["emit_socket"] = es
	if hz != "":
		mv["hit_zone"] = hz
	if str(mv.get("motion_style", "")) == "" or str(mv.get("emit_socket", "")) == "":
		_ensure_move_motion_sync(mv, str(mv.get("special_mode", "")))
	if str(mv.get("hit_zone", "")) == "":
		var cur_ms := str(mv.get("motion_style", ""))
		if "launch" in cur_ms:
			mv["hit_zone"] = "launcher"
		elif "low" in cur_ms:
			mv["hit_zone"] = "low"
		elif "slam" in cur_ms:
			mv["hit_zone"] = "slam"
		else:
			mv["hit_zone"] = "body"
	return mv

func _spawn_puppet_attack_swing_fx() -> void:
	if _puppet_swing_fx_done or _active_move.is_empty() or not is_instance_valid(vfx_parent):
		return
	_puppet_swing_fx_done = true
	SfxHelper.play(vfx_parent, "swing", -9.5, randf_range(0.95, 1.08))
	var sp_mode := str(_active_move.get("special_mode", ""))
	var elem_id := _resolve_move_vfx_element(_active_move, sp_mode)
	var rad := clampf(float(_active_move.get("radius", 2.1)), 1.8, 3.2)
	var eff_rad := clampf(rad * 0.72, 1.3, 2.4)
	var fx_col: Color = _active_move.get("fx_color", style_cfg.get("color", Color.CYAN)) as Color
	var is_heavy := bool(_active_move.get("causes_knockdown", false)) or bool(_active_move.get("is_finisher", false))
	var tilt := 12.0
	var mv_id := str(_active_move.get("id", ""))
	if mv_id in ["x1", "x2", "charge_break"]:
		tilt = 82.0
	elif mv_id in ["c2", "d_c", "d_x"]:
		tilt = -22.0
	elif mv_id in ["air_c", "air_x", "air_c2", "air_x_slam"]:
		tilt = 48.0
	if _is_martial_diet_basic_move(_active_move, sp_mode):
		var waist_pos := global_position + Vector3(0.0, 0.95, 0.0)
		var sock_name := str(_active_move.get("emit_socket", "right_hand"))
		var limb_pos := _get_attack_emit_transform(sock_name).origin
		if not limb_pos.is_finite() or limb_pos.distance_to(waist_pos) > 2.2:
			limb_pos = waist_pos + facing_dir * 0.28
		VfxHelper.spawn_martial_limb_whip(
			vfx_parent,
			limb_pos,
			facing_dir,
			clampf(rad * 0.62, 0.95, 1.60),
			tilt,
			is_heavy
		)
		return
	VfxHelper.spawn_elemental_attack_vfx(
		vfx_parent,
		global_position + Vector3(0.0, 0.95, 0.0),
		facing_dir,
		elem_id,
		rad,
		eff_rad,
		fx_col,
		is_heavy,
		0.85,
		tilt,
		0.20
	)

func _advance_net_attack_progress(delta: float) -> void:
	if state != State.ATTACK or _active_move.is_empty():
		_net_atk_prog = 0.0
		_net_phase_prog = 0.0
		_puppet_swing_fx_done = false
		return
	if freeze_timer > 0.0:
		return
	var t := _get_attack_timings()
	var tot := maxf(t.x + t.y + t.z, 0.05)
	_net_atk_prog = clampf(_net_atk_prog + delta / tot, 0.0, 1.0)
	var ph_dur := t.x if _attack_phase == "windup" else (t.y if _attack_phase == "active" else t.z)
	_net_phase_prog += delta / maxf(ph_dur, 0.02)
	if _net_phase_prog >= 1.0:
		if _attack_phase == "windup":
			_attack_phase = "active"
			_net_phase_prog = clampf(_net_phase_prog - 1.0, 0.0, 0.5)
		elif _attack_phase == "active":
			_attack_phase = "recovery"
			_net_phase_prog = clampf(_net_phase_prog - 1.0, 0.0, 0.5)
		else:
			_net_phase_prog = 1.0
	if _attack_phase == "active" and not _puppet_swing_fx_done:
		_spawn_puppet_attack_swing_fx()

func to_net_snapshot() -> Dictionary:
	var is_atk := (state == State.ATTACK and not _active_move.is_empty())
	var atk_p := _compute_current_attack_progress() if is_atk else Vector2.ZERO
	return {
		"p": [snappedf(global_position.x, 0.01), snappedf(global_position.y, 0.01), snappedf(global_position.z, 0.01)],
		"f": [snappedf(facing_dir.x, 0.01), snappedf(facing_dir.z, 0.01)],
		"st": int(state),
		"hp": snappedf(hp, 0.5),
		"mhp": snappedf(max_hp, 0.5),
		"mp": snappedf(mp, 0.5),
		"mmp": snappedf(max_mp, 0.5),
		"gd": snappedf(guard_hp, 0.5),
		"sk": stocks,
		"sy": int(style_id),
		"ac": int(accessory_id),
		"it": held_item_type,
		"id": held_item_durability,
		"ap": _attack_phase if is_atk else "",
		"am": str(_active_move.get("id", "")) if is_atk else "",
		"ms": str(_active_move.get("motion_style", "")) if is_atk else "",
		"es": str(_active_move.get("emit_socket", "")) if is_atk else "",
		"hz": str(_active_move.get("hit_zone", "")) if is_atk else "",
		"apg": snappedf(atk_p.x, 0.02),
		"ppg": snappedf(atk_p.y, 0.02),
		"asq": _attack_cast_seq,
		"dd": is_dead_or_respawning,
		"iv": snappedf(invincible_timer, 0.05),
		"fr": 1 if freeze_timer > 0.0 else 0,
		"aw": awakening_stage if is_awakened else 0,
		"ag": int(awakening_gauge),
		"hk": hit_reaction_kind,
		"hs": hit_reaction_seq,
		"vy": snappedf(velocity.y, 0.1),
		"bm": BODY_MORPH.encode_net_code(body_morph_id),
		"bw": BODY_MORPH.encode_weapon_net_code(body_weapon_id),
		"em": active_emote_id,
		"ev": 1 if active_emote_is_victory else 0,
	}

func apply_net_snapshot(d: Dictionary) -> void:
	var prev_hp := hp
	var p_arr: Array = d.get("p", [0.0, 0.0, 0.0])
	if p_arr.size() >= 3:
		_net_target_pos = Vector3(float(p_arr[0]), float(p_arr[1]), float(p_arr[2]))
		if not _net_has_snap or global_position.distance_to(_net_target_pos) > 4.5:
			global_position = _net_target_pos
		_net_has_snap = true
	velocity.y = float(d.get("vy", 0.0))
	var f_arr: Array = d.get("f", [0.0, 1.0])
	if f_arr.size() >= 2:
		var fv := Vector3(float(f_arr[0]), 0.0, float(f_arr[1]))
		if fv.length_squared() > 0.001:
			_net_target_facing = fv.normalized()

	var snap_bm := BODY_MORPH.decode_net_code(str(d.get("bm", "")))
	if snap_bm != "":
		var snap_bw := BODY_MORPH.decode_weapon_net_code(str(d.get("bw", "f")))
		if _net_ignore_bw_timer > 0.0:
			if snap_bw == body_weapon_id:
				_net_ignore_bw_timer = 0.0
			elif snap_bm != body_morph_id:
				equip_body_morph(snap_bm, false)
		elif snap_bw != body_weapon_id:
			body_weapon_id = snap_bw
			equip_body_morph(snap_bm, false)
		elif snap_bm != body_morph_id:
			equip_body_morph(snap_bm, false)
	else:
		var new_sy := int(d.get("sy", int(style_id)))
		if new_sy != int(style_id):
			apply_style(new_sy as CharacterStyleData.StyleId, false)
		var new_ac := int(d.get("ac", int(accessory_id)))
		if new_ac != int(accessory_id) or body_morph_id != "":
			equip_accessory(new_ac as CharacterStyleData.AccessoryId)

	var new_it := int(d.get("it", -1))
	var new_id := int(d.get("id", 0))
	if new_it != held_item_type or new_id != held_item_durability:
		held_item_type = new_it
		held_item_durability = new_id
		_rebuild_held_item_visual()

	state = int(d.get("st", int(State.IDLE))) as State
	hp = float(d.get("hp", hp))
	max_hp = float(d.get("mhp", max_hp))
	mp = float(d.get("mp", mp))
	max_mp = float(d.get("mmp", max_mp))
	guard_hp = float(d.get("gd", guard_hp))
	_update_guard_shield_visual()
	stocks = int(d.get("sk", stocks))
	var prev_net_phase := _attack_phase
	_attack_phase = str(d.get("ap", ""))
	var snap_am := str(d.get("am", ""))
	var snap_ms := str(d.get("ms", ""))
	var snap_es := str(d.get("es", ""))
	var snap_hz := str(d.get("hz", ""))
	var snap_asq := int(d.get("asq", _net_atk_seq))
	if state == State.ATTACK and snap_am != "":
		var is_new_cast := (snap_asq != _net_atk_seq) or (snap_am != _net_last_am)
		_net_atk_seq = snap_asq
		_net_last_am = snap_am
		_active_move = _restore_net_move_dict(snap_am, snap_ms, snap_es, snap_hz)
		var rx_apg := clampf(float(d.get("apg", 0.0)), 0.0, 1.0)
		var rx_ppg := clampf(float(d.get("ppg", 0.0)), 0.0, 1.0)
		if is_new_cast:
			_clear_blade_trails()
			_puppet_swing_fx_done = false
			if sd_rig != null:
				sd_rig._prev_attack_id = ""
			_net_atk_prog = rx_apg
			_net_phase_prog = rx_ppg
			if _attack_phase in ["active", "recovery"]:
				_spawn_puppet_attack_swing_fx()
		else:
			_net_atk_prog = maxf(_net_atk_prog, rx_apg)
			if _attack_phase != prev_net_phase:
				_net_phase_prog = rx_ppg
			else:
				_net_phase_prog = maxf(_net_phase_prog, rx_ppg)
			if _attack_phase == "active" and not _puppet_swing_fx_done:
				_spawn_puppet_attack_swing_fx()
	else:
		_active_move = {}
		_net_atk_prog = 0.0
		_net_phase_prog = 0.0
		_net_atk_seq = snap_asq
		_net_last_am = ""
		_puppet_swing_fx_done = false
	is_dead_or_respawning = bool(d.get("dd", false))
	invincible_timer = float(d.get("iv", 0.0))
	if sd_rig:
		sd_rig.set_frozen(int(d.get("fr", 0)) == 1)
	var snap_stage: int = int(d.get("aw", 0))
	var snap_aw := snap_stage >= 1
	awakening_gauge = float(d.get("ag", awakening_gauge))
	if snap_aw != is_awakened or (snap_aw and snap_stage != awakening_stage):
		if snap_aw:
			is_awakened = true
			awakening_stage = snap_stage
			if body_morph_id != "":
				var ba_col: Color = style_cfg.get("awk_color", accessory_cfg.get("color", Color.GOLD)) as Color
				if sd_rig:
					sd_rig.set_awakening_form("core_aura", ba_col, int(accessory_id))
					sd_rig.scale = Vector3.ONE * sd_rig.get_awakening_rig_scale()
			else:
				var info: Dictionary = RIG_DISPATCHER.get_stage2_awakening_info(int(accessory_id)) if snap_stage >= 2 else {}
				if info.is_empty():
					info = CharacterStyleData.get_awakening_info(accessory_id)
				if sd_rig:
					sd_rig.set_awakening_form(str(info["form"]), info["color"], int(accessory_id))
					sd_rig.scale = Vector3.ONE * sd_rig.get_awakening_rig_scale()
		else:
			_end_awakening()

	if hp < prev_hp - 0.5:
		var dmg := prev_hp - hp
		_notify_reach_hit_on_puppet()
		if sd_rig:
			sd_rig.trigger_hit_flash(0.045)
		if body_morph_id != "" and body_morph_id != BODY_MORPH.BODY_HEAVY:
			VfxHelper.spawn_martial_contact_impact(vfx_parent, global_position + Vector3(0.0, 1.05, 0.0) + facing_dir * 0.28, -facing_dir, dmg >= 4.0)
		else:
			VfxHelper.spawn_hit_sparks(vfx_parent, global_position + Vector3(0.0, 1.0, 0.0), Color(1.0, 0.78, 0.2), 9, 2.2)
		VfxHelper.spawn_damage_popup(vfx_parent, global_position, "-%d" % int(round(dmg)), Color(1.0, 0.9, 0.25))
		SfxHelper.play(vfx_parent, "hit_heavy" if dmg >= 13.0 else "hit_light", -7.0)
		if camera_rig:
			camera_rig.add_shake(0.35 if dmg >= 13.0 else 0.14)

	# Wave 18: 1:1 Online Hit-Reaction & Facial Expression Sync (matches Host physics identically!)
	var snap_hk := str(d.get("hk", ""))
	var snap_hs := int(d.get("hs", 0))
	if state == State.DOWNED:
		if hit_reaction_kind != "downed" or (sd_rig != null and sd_rig._hit_reaction_kind != "downed"):
			_apply_rig_hit_reaction("downed", -facing_dir, 1.0)
	elif snap_hk != "" and (snap_hs != hit_reaction_seq or snap_hk != hit_reaction_kind):
		hit_reaction_seq = snap_hs
		var r_int := 1.15 if snap_hk in ["launch", "knockback", "ground_bounce", "wall_splat"] else 0.95
		_apply_rig_hit_reaction(snap_hk, -facing_dir, r_int, false)
	elif snap_hk == "" and state in [State.IDLE, State.MOVE, State.DASH, State.GUARD, State.ATTACK]:
		hit_reaction_kind = ""

	var snap_em := str(d.get("em", "")).strip_edges()
	var snap_ev := int(d.get("ev", 0)) == 1
	if snap_em != "":
		if snap_em != active_emote_id or snap_ev != active_emote_is_victory:
			start_emote(snap_em, snap_ev, false)
	elif active_emote_id != "":
		if _local_emote_net_grace <= 0.0 and not active_emote_is_victory:
			cancel_emote(false)

	stats_changed.emit()

func get_weapon_archetype() -> String:
	if held_item_type == FieldItem.ItemType.POWER_BAT:
		return "heavy"
	if body_morph_id != "":
		return str(style_cfg.get("weapon_archetype", "fist"))
	match accessory_id:
		CharacterStyleData.AccessoryId.WIND_KATANA, CharacterStyleData.AccessoryId.LOL_ZED, CharacterStyleData.AccessoryId.NARUTO_PAIN:
			return "dual_sword"
		CharacterStyleData.AccessoryId.CYBER_BLADE, CharacterStyleData.AccessoryId.ADMIRAL_ICE, CharacterStyleData.AccessoryId.ADMIRAL_LIGHT, CharacterStyleData.AccessoryId.OP_LAW, CharacterStyleData.AccessoryId.OP_SHANKS, CharacterStyleData.AccessoryId.LOL_YASUO:
			return "sword"
		CharacterStyleData.AccessoryId.GRAVITY_HAMMER, CharacterStyleData.AccessoryId.LOL_LUX, CharacterStyleData.AccessoryId.OP_KAIDO:
			return "heavy"
	if style_id == CharacterStyleData.StyleId.WIND_SAMURAI:
		return "sword"
	return "fist"

func _force_recover_to_idle(reason: String = "") -> void:
	_active_move = {}
	_special_mode = ""
	_ultimate_chase_target = null
	_ultimate_surge_active = false
	_buffered_input = ""
	_buffered_special_slot = ""
	_buffer_timer = 0.0
	_buffered_just_frame = false
	_queued_extra_c = false
	_queued_x_after_c = false
	_just_frame_hit_elapsed = -1.0
	_bounce_hit_landed_elapsed = -1.0
	_is_manual_v_air_chase = false
	_bounce_magnet_target = null
	_ultimate_chase_target = null
	_ultimate_surge_active = false
	_just_frame_armed = false
	_just_frame_hit_bonus_consumed = false
	_just_frame_cancel_grace = 0.0
	_attack_elapsed = 0.0
	_attack_phase = ""
	attack_phase_name = ""
	attack_phase_progress = 0.0
	hit_reaction_kind = ""
	active_rubber_stretch_len = 0.0
	active_rubber_limb = "right_arm"
	active_gear3_inflate = false
	active_gear2_steam = false
	_attack_hit_done = false
	_attack_landed_this_move = false
	_multi_hit_stage = 0
	_chase_target = null
	_chase_window_timer = 0.0
	_charge_elapsed = 0.0
	_charge_ready_pinged = false
	_pending_knockdown = false
	_pending_ground_bounce = false
	_ground_bounce_done = false
	_clear_hit_state()
	_is_guard_crushed = false
	_release_grabbed_stun()
	freeze_timer = 0.0
	if sd_rig:
		sd_rig.set_frozen(false)
	guard_shield.visible = false
	_clear_blade_trails()
	velocity = Vector3.ZERO
	knockback_vel = Vector3.ZERO
	state = State.IDLE
	_reset_rig_neutral_pose()
	_state_stuck_timer = 0.0
	_last_watched_state = int(State.IDLE)

func _physics_process(delta: float) -> void:
	if not is_finite(delta) or delta <= 0.0:
		return
	if not is_finite(Engine.time_scale) or Engine.time_scale < 0.05:
		Engine.time_scale = 1.0

	if net_client_puppet:
		var is_local_pred := (self is PlayerFighter) and not is_dead_or_respawning and (state in [State.IDLE, State.MOVE, State.DASH])
		var pred_mv := _get_desired_move_vector() if is_local_pred else Vector3.ZERO
		var is_moving_pred := pred_mv.length_squared() > 0.01
		if is_moving_pred:
			var pred_dir := pred_mv.normalized()
			var pred_spd := BASE_SPEED * get_speed_mult() * (DASH_SPEED_MULT if _is_dash_held() else 1.0)
			global_position.x += pred_dir.x * pred_spd * delta
			global_position.z += pred_dir.z * pred_spd * delta
			facing_dir = _turn_dir_toward(facing_dir, pred_dir, TAU * 10.0 * delta)
		if _net_has_snap and _net_target_pos.is_finite():
			var snap_dist := global_position.distance_to(_net_target_pos)
			if snap_dist > 3.8:
				global_position = _net_target_pos
			else:
				var recon_rate := 10.5 if is_moving_pred else 22.0
				var alpha := 1.0 - exp(-recon_rate * delta)
				global_position = global_position.lerp(_net_target_pos, alpha)
			if not is_moving_pred:
				facing_dir = _turn_dir_toward(facing_dir, _net_target_facing, TAU * 7.5 * delta)
		visible = not is_dead_or_respawning
		guard_shield.visible = (state == State.GUARD)
		_set_invincible_visual(invincible_timer > 0.0)
		_update_visual_facing()
		var has_space_p := is_inside_tree() and PhysicsServer3D.body_get_space(get_rid()).is_valid()
		var puppet_grounded := (absf(velocity.y) < 1.2 and (is_on_floor() or (has_space_p and test_move(global_transform, Vector3(0.0, -0.22, 0.0)))))
		var puppet_spd := 1.0 if (is_moving_pred or state == State.MOVE or state == State.DASH) else 0.0
		var puppet_st := int(State.DASH if (is_moving_pred and _is_dash_held()) else (State.MOVE if is_moving_pred else state))
		_advance_net_attack_progress(delta)
		_rig_update_pose(delta, puppet_st, puppet_grounded, puppet_spd, _attack_phase, str(_active_move.get("id", "")), _net_atk_prog, get_weapon_archetype(), _net_phase_prog)
		_update_blade_trails(delta)
		return

	if is_dead_or_respawning or state == State.DEAD:
		return

	if not global_position.is_finite():
		global_position = Vector3.ZERO
	if not velocity.is_finite():
		velocity = Vector3.ZERO
	if not knockback_vel.is_finite():
		knockback_vel = Vector3.ZERO
	if not facing_dir.is_finite() or facing_dir.length_squared() < 0.0001:
		facing_dir = Vector3.FORWARD

	if _just_frame_hit_elapsed >= 0.0:
		_just_frame_hit_elapsed += delta
	if _bounce_hit_landed_elapsed >= 0.0:
		if state == State.ATTACK:
			_bounce_hit_landed_elapsed += delta
		else:
			_bounce_hit_landed_elapsed = -1.0

	# Minefield 3: VV escape tap window & cooldown MUST tick BEFORE hitstop return so VV pierces hitstop!
	if _vv_tap_timer > 0.0:
		_vv_tap_timer = maxf(0.0, _vv_tap_timer - delta)
		if _vv_tap_timer <= 0.0:
			_vv_tap_armed = false
	if _combo_escape_cd > 0.0:
		_combo_escape_cd = maxf(0.0, _combo_escape_cd - delta)

	if not net_client_puppet:
		if state == State.STUNNED:
			_real_stun_frames += 1
			var ffa_n := get_tree().get_nodes_in_group("fighters").size() if is_inside_tree() and get_tree() != null else 2
			var stun_f_cap := 136 if (ffa_n >= 3 and not boss_hit_hook.is_valid()) else 312
			if _real_stun_frames >= stun_f_cap:
				_real_stun_frames = 0
				_hitstop_timer = 0.0
				if visual_root:
					visual_root.position = Vector3.ZERO
				_total_stun_elapsed = 0.0
				if _pending_knockdown or _victim_ips_kd_forced:
					_pending_knockdown = false
					_victim_ips_kd_forced = false
					_reset_victim_combo_state()
					_begin_wakeup()
				else:
					_reset_victim_combo_state()
					_force_recover_to_idle("watchdog_stun_frames")
		else:
			_real_stun_frames = 0

	# Hitstop freeze frames: cap strictly <= 0.24s so hitstop can never stall gameplay forever!
	if _hitstop_timer > 0.0:
		_hitstop_timer = minf(_hitstop_timer, HITSTOP_MAX_CAP)
		_hitstop_timer -= delta
		_freeze_blade_trails_on_hitstop()
		if visual_root and _hitstop_shake_amp > 0.0:
			var phase := sin(_hitstop_timer * 210.0)
			var decay := clampf(_hitstop_timer / 0.09, 0.25, 1.0)
			var jit_dir := (Vector3.RIGHT * 0.55 + _hitstop_shake_axis * 0.45)
			jit_dir = jit_dir.normalized() if jit_dir.length_squared() > 0.001 else Vector3.RIGHT
			visual_root.position = jit_dir * (phase * _hitstop_shake_amp * decay)
		if _hitstop_timer <= 0.0:
			_hitstop_timer = 0.0
			_hitstop_shake_amp = 0.0
			if visual_root:
				visual_root.position = Vector3.ZERO
		if int(state) == _last_watched_state:
			_state_stuck_timer += delta
		else:
			_last_watched_state = int(state)
			_state_stuck_timer = 0.0
		if state == State.STUNNED:
			_total_stun_elapsed += delta
		return

	if _buffer_timer > 0.0:
		_buffer_timer -= delta
		if _buffer_timer <= 0.0:
			_buffer_timer = 0.0
			_buffered_input = ""
			_buffered_special_slot = ""
			_buffered_just_frame = false
			_queued_x_after_c = false

	# Ring-Out detection
	if global_position.y < ArenaBuilder.RING_OUT_Y:
		_trigger_death("RING OUT!")
		return

	# Throttled continuous HUD sync (only mark dirty on actual change, flush at 20 Hz)
	_hud_emit_accum += delta
	if _no_mp_feedback_cd > 0.0:
		_no_mp_feedback_cd = maxf(0.0, _no_mp_feedback_cd - delta)
	if pve_crisis_cd > 0.0:
		pve_crisis_cd = maxf(0.0, pve_crisis_cd - delta)
	if _grab_cooldown > 0.0:
		_grab_cooldown = maxf(0.0, _grab_cooldown - delta)
	if _last_mp_spent_amount > 0.0:
		_last_mp_spent_move_elapsed += delta
		if _last_mp_spent_move_elapsed > 0.12:
			_last_mp_spent_amount = 0.0
	if _yasuo_q_timer > 0.0:
		_yasuo_q_timer = maxf(0.0, _yasuo_q_timer - delta)
		if _yasuo_q_timer <= 0.0:
			_yasuo_q_stacks = 0
	if training_infinite_mp:
		mp_noncombat_idle_sec = 0.0
		is_mp_decaying = false
		if mp < max_mp:
			mp = max_mp
			_hud_dirty = true
		if body_morph_id != "":
			if awakening_gauge > 0.0:
				awakening_gauge = 0.0
				_hud_dirty = true
		elif not is_awakened and awakening_gauge < 100.0:
			awakening_gauge = 100.0
			_hud_dirty = true
	elif state != State.DEAD:
		if pve_mp_regen_mult > 1.001 and mp < max_mp:
			mp = minf(max_mp, mp + (PASSIVE_MP_REGEN + 1.8 * (pve_mp_regen_mult - 1.0)) * delta)
			_hud_dirty = true
		mp_noncombat_idle_sec = 0.0
		is_mp_decaying = false
	else:
		is_mp_decaying = false

	if is_awakened:
		if _awakening_stage_lock > 0.0:
			_awakening_stage_lock = maxf(0.0, _awakening_stage_lock - delta)
		awakening_timer -= delta
		var dur_ref: float = (16.0 if awakening_stage >= 2 else AWAKENING_DURATION) + pve_awk_dur_bonus
		awakening_gauge = clampf((awakening_timer / maxf(dur_ref, 0.01)) * 100.0, 0.0, 100.0)
		_hud_dirty = true
		if awakening_timer <= 0.0:
			_end_awakening()

	if invincible_timer > 0.0:
		invincible_timer = maxf(0.0, invincible_timer - delta)
	if wakeup_invincible_timer > 0.0:
		wakeup_invincible_timer = maxf(0.0, wakeup_invincible_timer - delta)
	_set_invincible_visual(is_invincible() or is_wakeup_invulnerable())

	# #10 Real-time OTG floor pulse ring countdown sync
	if get_hit_state() == HitState.DOWNED_OTG_PICKUP:
		var otg_ctrl := _ensure_hit_state_vfx_binding()
		if otg_ctrl != null:
			otg_ctrl.call("update_otg_ring_ratio", self, get_otg_window_ratio(), global_position)
			_was_otg_ring_synced = true
	elif _was_otg_ring_synced:
		_was_otg_ring_synced = false
		var clear_ctrl := _ensure_hit_state_vfx_binding()
		if clear_ctrl != null:
			clear_ctrl.call("clear_otg_ring", self)

	# Decay combat windows
	if _local_emote_net_grace > 0.0:
		_local_emote_net_grace = maxf(0.0, _local_emote_net_grace - delta)
	if active_emote_id != "":
		if is_dead_or_respawning or state in [State.STUNNED, State.DOWNED, State.DEAD]:
			cancel_emote()
		elif not active_emote_is_victory:
			if state != State.IDLE or not is_on_floor() or _get_desired_move_vector().length_squared() > 0.01 or _is_dash_held() or _is_guard_held() or _is_aiming():
				cancel_emote()
	if _guard_counter_timer > 0.0:
		_guard_counter_timer = maxf(0.0, _guard_counter_timer - delta)
	if _airborne_chase_grace_timer > 0.0:
		_airborne_chase_grace_timer = maxf(0.0, _airborne_chase_grace_timer - delta)
	if _ukemi_timer > 0.0:
		_ukemi_timer = maxf(0.0, _ukemi_timer - delta)
	if _wall_bounce_cd > 0.0:
		_wall_bounce_cd = maxf(0.0, _wall_bounce_cd - delta)
	if _passthrough_lock_timer > 0.0:
		_passthrough_lock_timer = maxf(0.0, _passthrough_lock_timer - delta)
	if _freeze_immunity_timer > 0.0:
		_freeze_immunity_timer = maxf(0.0, _freeze_immunity_timer - delta)
	if _freeze_mash_cooldown > 0.0:
		_freeze_mash_cooldown = maxf(0.0, _freeze_mash_cooldown - delta)
	if _freeze_immune_popup_cd > 0.0:
		_freeze_immune_popup_cd = maxf(0.0, _freeze_immune_popup_cd - delta)
	if last_just_frame_timer > 0.0:
		last_just_frame_timer = maxf(0.0, last_just_frame_timer - delta)
	if _just_frame_cancel_grace > 0.0:
		_just_frame_cancel_grace = maxf(0.0, _just_frame_cancel_grace - delta)
		if _just_frame_cancel_grace <= 0.0 and state != State.ATTACK:
			_just_frame_armed = false

	# Guard gauge drain (15/s while guarding) & auto-recovery (20/s when guard released)
	if state == State.GUARD:
		guard_hp = maxf(0.0, guard_hp - GUARD_DRAIN_PER_SEC * delta)
		_update_guard_shield_visual()
		_hud_dirty = true
		if guard_hp <= 0.0:
			_trigger_guard_crush(Vector3.ZERO, 0.0)
	elif not _is_guard_crushed and guard_hp < max_guard_hp:
		guard_hp = minf(max_guard_hp, guard_hp + GUARD_REGEN_PER_SEC * delta)
		_update_guard_shield_visual()
		_hud_dirty = true

	if _hud_dirty and _hud_emit_accum >= 0.05:
		_hud_dirty = false
		_hud_emit_accum = 0.0
		stats_changed.emit()

	# Live HUD hit-combo decay
	if _hit_combo_timer > 0.0:
		_hit_combo_timer -= delta
		if _hit_combo_timer <= 0.0:
			_hit_combo_count = 0
			combo_total_damage = 0.0
			combo_just_count = 0
			combo_dash_cancels_used = 0
			combo_updated.emit(0, "")

	# Combo & chase windows decay
	_last_c_step_elapsed = minf(_last_c_step_elapsed + delta, 99.0)
	if state == State.ATTACK and (str(_active_move.get("id", "")) in ["c1", "c2", "c3", "c4"] or (body_morph_id == "" and str(_active_move.get("id", "")) == "d_c")):
		_c_neutral_elapsed = 0.0
	else:
		_c_neutral_elapsed = minf(_c_neutral_elapsed + delta, 99.0)
	if _combo_reset_timer > 0.0:
		_combo_reset_timer -= delta
		if _combo_reset_timer <= 0.0:
			_combo_step = 0
			_combo_kind = ""

	if _chase_window_timer > 0.0:
		_chase_window_timer -= delta
		if _chase_window_timer <= 0.0:
			_chase_target = null
			_chase_kind = ""
			_chase_step = 0

	if sonic_mark_timer > 0.0:
		sonic_mark_timer = maxf(0.0, sonic_mark_timer - delta)
		if sonic_mark_timer <= 0.0 or not is_instance_valid(sonic_mark_target) or sonic_mark_target.is_dead_or_respawning:
			sonic_mark_target = null
			sonic_mark_timer = 0.0
			active_leesin_mark_timer = 0.0
			active_leesin_mark_target_pos = Vector3.ZERO
		else:
			active_leesin_mark_timer = sonic_mark_timer
			active_leesin_mark_target_pos = sonic_mark_target.global_position
			_sonic_mark_vfx_cd -= delta
			if _sonic_mark_vfx_cd <= 0.0:
				_sonic_mark_vfx_cd = 0.34
				var mp := sonic_mark_target.global_position + Vector3(0.0, 1.15, 0.0)
				VfxHelper.spawn_shockwave_ring(vfx_parent, mp, Color(0.58, 0.95, 1.0), 0.24, 1.85, 0.24)
	else:
		active_leesin_mark_timer = 0.0
		active_leesin_mark_target_pos = Vector3.ZERO

	if active_zed_shadow_attack_timer > 0.0:
		active_zed_shadow_attack_timer = maxf(0.0, active_zed_shadow_attack_timer - delta)
	if active_zed_shadow_timer > 0.0:
		active_zed_shadow_timer = maxf(0.0, active_zed_shadow_timer - delta)
		if active_zed_shadow_timer <= 0.0:
			active_zed_shadow_pos = Vector3.ZERO
			active_zed_shadow_attack_timer = 0.0
		else:
			_zed_shadow_vfx_cd -= delta
			if _zed_shadow_vfx_cd <= 0.0 and is_instance_valid(vfx_parent):
				_zed_shadow_vfx_cd = 0.48
				VfxHelper.spawn_shockwave_ring_exact(vfx_parent, active_zed_shadow_pos + Vector3(0.0, 0.14, 0.0), Color(0.88, 0.16, 0.52), 0.95, 0.28)

	if active_law_room_timer > 0.0:
		active_law_room_timer = maxf(0.0, active_law_room_timer - delta)
		if active_law_room_timer <= 0.0:
			active_law_room_pos = Vector3.ZERO
		else:
			_law_room_vfx_cd -= delta
			if _law_room_vfx_cd <= 0.0 and is_instance_valid(vfx_parent):
				_law_room_vfx_cd = 0.68
				VfxHelper.spawn_room_dome(vfx_parent, active_law_room_pos, active_law_room_radius, 0.72)

	if slow_timer > 0.0:
		slow_timer = maxf(0.0, slow_timer - delta)
		if slow_timer <= 0.0:
			slow_mult = 1.0
		else:
			_slow_vfx_cd -= delta
			if _slow_vfx_cd <= 0.0:
				_slow_vfx_cd = 0.42
				VfxHelper.spawn_shockwave_ring(vfx_parent, global_position + Vector3(0.0, 0.12, 0.0), Color(0.55, 0.92, 1.0), 0.20, 1.65, 0.22)

	if _bound_escape_window_timer > 0.0:
		_bound_escape_window_timer = maxf(0.0, _bound_escape_window_timer - delta)
	if _bound_compress_timer > 0.0:
		_bound_compress_timer = maxf(0.0, _bound_compress_timer - delta)
	if _recent_jump_timer > 0.0:
		_recent_jump_timer = maxf(0.0, _recent_jump_timer - delta)
	if _air_rejump_window_timer > 0.0:
		_air_rejump_window_timer = maxf(0.0, _air_rejump_window_timer - delta)
	if _jw_after_dx_timer > 0.0:
		_jw_after_dx_timer = maxf(0.0, _jw_after_dx_timer - delta)
	if _jw_after_dc_timer > 0.0:
		_jw_after_dc_timer = maxf(0.0, _jw_after_dc_timer - delta)
		if _jw_after_dc_timer <= 0.0:
			_jw_after_dc_pickup = false
	if _jw_cmd_grab_bounced_timer > 0.0:
		_jw_cmd_grab_bounced_timer = maxf(0.0, _jw_cmd_grab_bounced_timer - delta)
	if _escape_pose_timer > 0.0:
		if state in [State.ATTACK, State.GUARD, State.DASH, State.STUNNED, State.DOWNED]:
			_escape_pose_timer = 0.0
		else:
			_escape_pose_timer = maxf(0.0, _escape_pose_timer - delta)
			if _escape_pose_timer <= 0.0 and hit_reaction_kind in ["escape_backflip", "escape_tech_stand"]:
				hit_reaction_kind = ""

	# Freeze status (Aokiji Ice Time / Ice Age): capped <= 1.15s, mash accelerates thaw, 4.0s immunity after thaw!
	if freeze_timer > 0.0:
		var mash_vec := _get_desired_move_vector()
		if mash_vec.length_squared() > 0.25 and mash_vec.distance_squared_to(_last_freeze_mash_vec) > 0.55:
			_last_freeze_mash_vec = mash_vec
			_accelerate_freeze_thaw(FREEZE_MASH_REDUCTION)
		elif mash_vec.length_squared() <= 0.05:
			_last_freeze_mash_vec = Vector3.ZERO
		if freeze_timer > 0.0:
			freeze_timer = maxf(0.0, freeze_timer - delta)
			knockback_vel = Vector3.ZERO
			velocity.x = 0.0
			velocity.z = 0.0
			if freeze_timer <= 0.0:
				_freeze_hit_count = 0
				_freeze_immunity_timer = FREEZE_IMMUNITY_DURATION
				if sd_rig:
					sd_rig.set_frozen(false)

	# Knockback horizontal friction (lighter air drag & tailored supine screw-slide deceleration!)
	var kb_fric: float = SCREW_SLIDE_DECEL if _screw_slide_timer > 0.0 else (CharacterStyleData.KNOCKBACK_FRICTION if is_on_floor() else (1.8 if _pending_screw_slide else 3.6))
	knockback_vel.x = move_toward(knockback_vel.x, 0.0, kb_fric * delta)
	knockback_vel.z = move_toward(knockback_vel.z, 0.0, kb_fric * delta)
	_prev_frame_vy = velocity.y

	# Gravity (suspended during chase dash or hover; progressive juggle gravity scaling in extended combos!)
	if state == State.CHASE_DASH:
		pass
	elif state == State.STUNNED and _wall_splat_stick_timer > 0.0:
		velocity.y = 0.0
	elif state == State.ATTACK and (
		_special_mode in ["esper_air_c", "cyber_rain", "yasuo_last_breath", "awk_cyber_meteor_rain", "awk_yasuo_nightbringer_r"]
		or (bool(_active_move.get("awakened_skill", false)) and str(_active_move.get("awakened_slot", "")) == "j_x" and (bool(_active_move.get("spawns_projectile", false)) or float(_active_move.get("step_in_impulse", 1.0)) <= 0.5))
	):
		velocity.y = maxf(velocity.y - GRAVITY * pve_gravity_mult * 0.2 * delta, -1.5)
	elif state == State.STUNNED and _bound_rebound_pending:
		velocity.y = 0.0
	elif state == State.STUNNED and not is_on_floor():
		if _bounce_rebound_active:
			velocity.y -= GRAVITY * pve_gravity_mult * GROUND_BOUNCE_GRAVITY_MULT * delta
		elif _airborne_chase_grace_timer > 0.0 and _victim_combo_hits <= 2 and not _victim_combo_ext_used:
			velocity.y -= GRAVITY * pve_gravity_mult * AIRBORNE_LAUNCH_GRAVITY_MULT * delta
		else:
			velocity.y -= GRAVITY * pve_gravity_mult * _get_juggle_gravity_mult() * delta
	elif not is_on_floor():
		# Crisp Lost Saga / GetAmped jump arc: subtle apex hang-time on intentional jumps ONLY (never delays stunned fall!)
		var apex_g_mult := 0.78 if (state != State.STUNNED and absf(velocity.y) < 3.4) else 1.0
		velocity.y -= GRAVITY * pve_gravity_mult * apex_g_mult * delta
	else:
		if not _was_on_floor_prev and not is_dead_or_respawning and state != State.DOWNED and is_instance_valid(vfx_parent):
			VfxHelper.spawn_dust(vfx_parent, global_position, 4)
			VfxHelper.spawn_shockwave_ring(vfx_parent, global_position + Vector3(0.0, 0.10, 0.0), Color(0.85, 0.90, 0.98), 0.25, 1.55, 0.18)
		if velocity.y <= 0.0:
			velocity.y = -0.5
		_air_dash_momentum = 1.0
		if state != State.ATTACK and velocity.y <= 0.5:
			_reset_air_combo_tracking()
	_was_on_floor_prev = is_on_floor()

	# State-machine Watchdog (runs BEFORE _process_state so stuck states recover immediately):
	var cur_st := int(state)
	if cur_st != _last_watched_state:
		_last_watched_state = cur_st
		_state_stuck_timer = 0.0
	else:
		_state_stuck_timer += delta

	if state == State.STUNNED:
		_total_stun_elapsed += delta
		_victim_combo_elapsed += delta
		if _victim_combo_elapsed >= COMBO_MAX_DURATION_SEC and not _victim_ips_kd_forced:
			_victim_ips_kd_forced = true
			_pending_knockdown = true
			_pending_ground_bounce = false
			_pending_screw_slide = false
			_screw_slide_timer = 0.0
			velocity.y = minf(velocity.y, -6.0)
	else:
		_total_stun_elapsed = 0.0

	var live_ftr_cnt := get_tree().get_nodes_in_group("fighters").size() if is_inside_tree() and get_tree() != null else 2
	var is_multi_ffa_dogpile := (live_ftr_cnt >= 3 and not boss_hit_hook.is_valid())
	var max_stun_watch := 1.80 if is_multi_ffa_dogpile else 5.20
	if state == State.ATTACK and (_active_move.is_empty() or _state_stuck_timer > 2.4):
		_force_recover_to_idle("watchdog_attack")
	elif state == State.CHARGING and _state_stuck_timer > 3.0:
		_force_recover_to_idle("watchdog_charge")
	elif state == State.CHASE_DASH and _state_stuck_timer > 1.4:
		_force_recover_to_idle("watchdog_chase")
	elif state == State.GRAB_HOLD and _state_stuck_timer > 2.2:
		_force_recover_to_idle("watchdog_grab")
	elif state == State.STUNNED and ((_hitstun_timer <= 0.0 and _state_stuck_timer > 0.45 and not _pending_knockdown and _screw_slide_timer <= 0.0 and _wall_splat_stick_timer <= 0.0) or _state_stuck_timer > (max_stun_watch + 0.08) or _total_stun_elapsed > max_stun_watch):
		_total_stun_elapsed = 0.0
		if _pending_knockdown or _victim_ips_kd_forced:
			_pending_knockdown = false
			_victim_ips_kd_forced = false
			_reset_victim_combo_state()
			_begin_wakeup()
		else:
			_reset_victim_combo_state()
			_force_recover_to_idle("watchdog_stun")
	elif state in [State.THROW_WINDUP, State.THROW_RECOVERY, State.WAKEUP_ROLL, State.BRAKE] and _state_stuck_timer > 1.5:
		_force_recover_to_idle("watchdog_transient")
	elif state == State.DOWNED and _state_stuck_timer > 3.0:
		_begin_wakeup()

	_process_state(delta)
	if is_on_floor() and velocity.y <= 0.85:
		_airborne_time = 0.0
	else:
		_airborne_time += delta
	_apply_soft_body_separation(delta)

	if not global_position.is_finite():
		global_position = Vector3.ZERO
	if not velocity.is_finite():
		velocity = Vector3.ZERO
	if not knockback_vel.is_finite():
		knockback_vel = Vector3.ZERO
	if not facing_dir.is_finite() or facing_dir.length_squared() < 0.0001:
		facing_dir = Vector3.FORWARD

	# Anti-Infinite IPS & Extension reset ONLY when victim genuinely recovers to grounded neutral (NEVER on Tag Cancel!)
	if state in [State.IDLE, State.MOVE, State.GUARD, State.DASH, State.BRAKE, State.AIMING] and is_on_floor() and not _pending_knockdown and _hitstun_timer <= 0.0:
		_reset_victim_combo_state()

	if state in [State.IDLE, State.MOVE, State.GUARD, State.DASH, State.BRAKE, State.AIMING] and hit_reaction_kind != "" and _escape_pose_timer <= 0.0:
		hit_reaction_kind = ""
	if state in [State.IDLE, State.MOVE, State.GUARD, State.DASH, State.BRAKE, State.AIMING] and hit_state != HitState.NONE:
		_clear_hit_state()

	_update_visual_facing()
	_update_ground_shadow()

	var phase_res := _sync_attack_phase_and_gimmick_telemetry()
	if sd_rig:
		var flat_spd := Vector2(velocity.x, velocity.z).length()
		var spd_ratio := flat_spd / maxf(BASE_SPEED, 0.01)
		_rig_update_pose(delta, int(state), is_on_floor() and velocity.y <= 1.15, spd_ratio, _attack_phase, str(_active_move.get("id", "")), float(phase_res.x), get_weapon_archetype(), float(phase_res.y))
		_update_blade_trails(delta)

func _update_ground_shadow() -> void:
	if _ground_shadow == null or not is_instance_valid(_ground_shadow):
		return
	if is_dead_or_respawning or not visible:
		_ground_shadow.visible = false
		return
	var floor_y := 0.0
	var has_floor := false
	var w3d := get_world_3d()
	if w3d != null and w3d.direct_space_state != null:
		var q := PhysicsRayQueryParameters3D.create(global_position + Vector3(0.0, 0.35, 0.0), global_position + Vector3(0.0, -14.0, 0.0))
		q.collision_mask = 1
		var hit := w3d.direct_space_state.intersect_ray(q)
		if not hit.is_empty():
			floor_y = float((hit["position"] as Vector3).y)
			has_floor = true
	if not has_floor:
		_ground_shadow.visible = false
		return
	_ground_shadow.visible = true
	var h_above := maxf(0.0, global_position.y - floor_y)
	var body_mult := 0.80 if body_morph_id == BODY_MORPH.BODY_AGILE else (1.38 if body_morph_id == BODY_MORPH.BODY_HEAVY else 1.02)
	var height_shrink := clampf(1.0 - h_above * 0.125, 0.44, 1.0)
	var s_xz := body_mult * height_shrink
	_ground_shadow.global_position = Vector3(global_position.x, floor_y + 0.025, global_position.z)
	_ground_shadow.scale = Vector3(s_xz, 1.0, s_xz)
	if _ground_shadow_mat != null:
		_ground_shadow_mat.albedo_color.a = clampf(0.58 - h_above * 0.085, 0.20, 0.58)

func _sync_attack_phase_and_gimmick_telemetry() -> Vector2:
	var prog := _compute_current_attack_progress()
	var atk_prog := prog.x
	var phase_prog := prog.y
	if state == State.ATTACK and not _active_move.is_empty():
		attack_phase_name = _attack_phase
		attack_phase_progress = phase_prog
		var is_luffy := (body_morph_id == "" and not _has_rig_body_morph() and (get_effective_skill_accessory_id() == CharacterStyleData.AccessoryId.RUBBER_FIST or _special_mode in ["aim_rubber_pistol", "aim_rubber_bazooka", "rubber_gatling", "luffy_jet_rifle", "luffy_gigant_axe"]))
		if is_luffy:
			var lm := _get_move_hitbox_metrics(_active_move, _special_mode)
			var max_len := float(lm.get("reach_len", float(_active_move.get("melee_reach", 3.0))))
			var stretch_mult := 0.0
			if _attack_phase == "windup":
				stretch_mult = 0.18 * phase_prog
			elif _attack_phase == "active":
				stretch_mult = clampf(0.35 + 0.65 * sin(minf(phase_prog, 1.0) * PI * 0.5), 0.35, 1.0)
			elif _attack_phase == "recovery":
				stretch_mult = maxf(0.0, 1.0 - phase_prog)
			active_rubber_stretch_len = max_len * stretch_mult
			if _special_mode == "aim_rubber_pistol":
				active_rubber_limb = "right_arm"
				active_gear3_inflate = false
				active_gear2_steam = false
			elif _special_mode == "aim_rubber_bazooka":
				active_rubber_limb = "both_arms"
				active_gear3_inflate = true
				active_gear2_steam = false
			elif _special_mode == "rubber_gatling":
				active_rubber_limb = "both_arms"
				active_gear3_inflate = false
				active_gear2_steam = true
			elif _special_mode == "luffy_jet_rifle":
				active_rubber_limb = "right_arm"
				active_gear3_inflate = false
				active_gear2_steam = true
			elif _special_mode == "luffy_gigant_axe":
				active_rubber_limb = "right_leg"
				active_gear3_inflate = true
				active_gear2_steam = false
			else:
				active_rubber_limb = str(_active_move.get("rubber_limb", "right_arm"))
				active_gear3_inflate = bool(_active_move.get("gear3_inflate", false))
				active_gear2_steam = bool(_active_move.get("gear2_steam", false))
		else:
			active_rubber_stretch_len = 0.0
			active_rubber_limb = "right_arm"
			active_gear3_inflate = false
			active_gear2_steam = false
	else:
		attack_phase_name = ""
		attack_phase_progress = 0.0
		active_rubber_stretch_len = 0.0
		active_rubber_limb = "right_arm"
		active_gear3_inflate = false
		active_gear2_steam = false
	return Vector2(atk_prog, phase_prog)


static func _get_special_sync_table() -> Dictionary:
	if not _special_sync_cache.is_empty():
		return _special_sync_cache
	_special_sync_cache = {
		# Shared base/system specials
		"mp_misfire": ["cross_right", "right_hand", 3.0, "light"],
		"bat_swing": ["spin_slash_360", "weapon_tip", 7.5, "knockback"],
		"esper_air_c": ["beam_cast", "right_hand", 3.5, "heavy"],
		"esper_air_drop": ["overhead_slam", "chest", 6.5, "heavy"],
		"brawler_air_c": ["roundhouse_kick", "right_foot", 6.0, "light"],
		"air_dive": ["air_dive_kick", "right_foot", 8.5, "knockback"],
		# Kaido
		"kaido_bolo_breath": ["beam_cast", "mouth", 0.0, "knockback"],
		"kaido_demolition_gust": ["iaido_draw_slash", "weapon_tip", 2.0, "knockback"],
		"kaido_ragnaraku": ["overhead_slam", "weapon_tip", 16.0, "knockback"],
		"kaido_flaming_dragon": ["dash_shoulder_ram", "chest", 14.0, "knockback"],
		"kaido_dragon_twister": ["air_dive_kick", "chest", 6.0, "knockback"],
		# Luffy
		"aim_rubber_pistol": ["cross_right", "right_hand", 3.5, "knockback"],
		"aim_rubber_bazooka": ["beam_cast", "chest", 4.5, "knockback"],
		"rubber_gatling": ["rapid_flurry", "right_hand", 5.0, "knockback"],
		"luffy_jet_rifle": ["dash_shoulder_ram", "right_hand", 16.0, "knockback"],
		"luffy_gigant_axe": ["air_dive_kick", "right_foot", 5.0, "knockback"],
		# Zoro
		"aim_zoro_pound": ["cross_right", "weapon_tip", 3.0, "heavy"],
		"aim_zoro_tatsumaki": ["spin_slash_360", "chest", 2.5, "launch"],
		"zoro_sanzen_sekai": ["iaido_draw_slash", "weapon_tip", 16.0, "knockback"],
		"zoro_asura_dash": ["dash_shoulder_ram", "chest", 15.5, "knockback"],
		"zoro_tiger_hunt": ["air_dive_kick", "weapon_tip", 12.0, "knockback"],
		# Ace
		"aim_fireball": ["cross_right", "right_hand", 5.0, "knockback"],
		"flame_eruption": ["beam_cast", "right_hand", 0.0, "launch"],
		"flame_emperor": ["rasengan_charge", "right_hand", 0.0, "knockback"],
		"aim_flame_storm": ["beam_cast", "right_hand", 0.0, "knockback"],
		"flame_rush": ["dash_shoulder_ram", "right_hand", 11.5, "knockback"],
		"flame_meteor": ["overhead_slam", "chest", 6.5, "knockback"],
		# Shanks
		"aim_shanks_slash": ["iaido_draw_slash", "weapon_tip", 6.0, "knockback"],
		"aim_shanks_haki": ["beam_cast", "chest", 0.0, "knockback"],
		"shanks_kamusari": ["iaido_draw_slash", "weapon_tip", 16.0, "knockback"],
		"shanks_charge": ["iaido_draw_slash", "weapon_tip", 15.0, "knockback"],
		"shanks_divine_dive": ["overhead_slam", "weapon_tip", 12.0, "knockback"],
		# Law
		"aim_law_shambles": ["iaido_draw_slash", "weapon_tip", 0.0, "launch"],
		"aim_law_radio": ["cross_right", "weapon_tip", 14.5, "knockback"],
		"law_gamma_knife": ["cross_right", "right_hand", 6.0, "knockback"],
		"law_takt_surge": ["cross_right", "weapon_tip", 16.0, "knockback"],
		"law_takt_air": ["overhead_slam", "right_hand", 6.0, "knockback"],
		# Akainu
		"aim_magma_meigo": ["rasengan_charge", "right_hand", 8.0, "knockback"],
		"aim_magma_eruption": ["beam_cast", "right_hand", 5.0, "knockback"],
		"magma_meteor_rain": ["rapid_flurry", "right_hand", 1.5, "knockback"],
		"magma_hound_dash": ["dash_shoulder_ram", "right_hand", 16.0, "knockback"],
		"magma_crimson_drop": ["overhead_slam", "right_hand", 6.0, "knockback"],
		# Aokiji
		"aim_ice_partisan": ["beam_cast", "right_hand", 2.0, "heavy"],
		"aim_ice_time": ["grab_throw", "right_hand", 15.0, "heavy"],
		"ice_age": ["overhead_slam", "left_hand", 0.0, "heavy"],
		"ice_capsule_dash": ["dash_shoulder_ram", "chest", 16.0, "heavy"],
		"ice_glacier_drop": ["air_dive_kick", "right_foot", 5.0, "knockback"],
		# Kizaru
		"aim_light_yata": ["roundhouse_kick", "right_foot", 6.0, "knockback"],
		"aim_light_sword": ["iaido_draw_slash", "weapon_tip", 12.0, "knockback"],
		"light_yasakani": ["beam_cast", "left_hand", 0.0, "knockback"],
		"light_kick_beam": ["air_dive_kick", "right_foot", 15.0, "knockback"],
		# Gravity Hammer
		"aim_gravity_pull": ["beam_cast", "left_hand", 0.0, "heavy"],
		"aim_gravity_smash": ["overhead_slam", "weapon_tip", 5.5, "knockback"],
		"hammer_cyclone": ["spin_slash_360", "weapon_tip", 11.5, "knockback"],
		"gravity_meteor_slam": ["overhead_slam", "weapon_tip", 3.5, "knockback"],
		# Naruto
		"aim_shadow_clone": ["beam_cast", "left_hand", 0.0, "launch"],
		"aim_rasengan": ["rasengan_charge", "right_hand", 16.0, "knockback"],
		"rasenshuriken": ["kunai_throw", "right_hand", 2.0, "knockback"],
		"naruto_bijuu_beam": ["beam_cast", "mouth", 0.0, "knockback"],
		"naruto_twin_rasen": ["rasengan_charge", "right_hand", 16.0, "knockback"],
		"naruto_oodama_drop": ["overhead_slam", "right_hand", 4.0, "knockback"],
		# Sasuke
		"aim_hiraishin": ["iaido_draw_slash", "weapon_tip", 4.0, "launch"],
		"aim_chidori": ["cross_right", "right_hand", 16.0, "knockback"],
		"lightning_kirin": ["beam_cast", "right_hand", 0.0, "knockback"],
		"sasuke_lightning_dash": ["dash_shoulder_ram", "right_hand", 16.0, "knockback"],
		"sasuke_chidori_dive": ["overhead_slam", "right_hand", 5.0, "knockback"],
		# Itachi
		"aim_itachi_fireball": ["beam_cast", "mouth", 2.0, "knockback"],
		"aim_itachi_amaterasu": ["beam_cast", "left_hand", 0.0, "knockback"],
		"itachi_susanoo": ["iaido_draw_slash", "weapon_tip", 6.0, "knockback"],
		"itachi_crow_dash": ["dash_shoulder_ram", "chest", 16.0, "knockback"],
		"itachi_crow_storm": ["air_dive_kick", "chest", 10.5, "knockback"],
		# Pain
		"aim_pain_bansho": ["beam_cast", "left_hand", 0.0, "heavy"],
		"aim_pain_shinra": ["beam_cast", "chest", 0.0, "knockback"],
		"pain_chibaku": ["overhead_slam", "right_hand", 0.0, "knockback"],
		"pain_asura_rush": ["dash_shoulder_ram", "chest", 16.0, "knockback"],
		"pain_almighty_drop": ["overhead_slam", "right_hand", 2.0, "knockback"],
		# Yasuo
		"aim_yasuo_q3": ["iaido_draw_slash", "weapon_tip", 5.0, "launch"],
		"aim_yasuo_e": ["dash_shoulder_ram", "chest", 16.0, "knockback"],
		"yasuo_last_breath": ["rapid_flurry", "weapon_tip", 4.0, "knockback"],
		"yasuo_gale_dash": ["spin_slash_360", "weapon_tip", 15.5, "knockback"],
		"yasuo_airblade": ["overhead_slam", "weapon_tip", 6.5, "launch"],
		# Lee Sin
		"aim_leesin_q": ["beam_cast", "right_hand", 0.0, "light"],
		"aim_leesin_q2": ["air_dive_kick", "right_foot", 16.0, "launch"],
		"aim_leesin_e": ["overhead_slam", "right_hand", 1.5, "knockback"],
		"leesin_dragon_kick": ["roundhouse_kick", "right_foot", 6.0, "knockback"],
		"leesin_iron_rush": ["dash_shoulder_ram", "chest", 15.5, "knockback"],
		"leesin_resonating_drop": ["air_dive_kick", "right_foot", 5.0, "knockback"],
		# Zed
		"aim_zed_q": ["kunai_throw", "right_hand", 1.5, "heavy"],
		"aim_zed_e": ["spin_slash_360", "weapon_tip", 3.0, "knockback"],
		"zed_death_mark": ["iaido_draw_slash", "weapon_tip", 14.0, "knockback"],
		"zed_shadow_dash": ["dash_shoulder_ram", "chest", 15.5, "knockback"],
		"zed_shadow_drop": ["overhead_slam", "weapon_tip", 10.0, "knockback"],
		# Lux
		"aim_lux_q": ["beam_cast", "weapon_tip", 2.0, "heavy"],
		"aim_lux_e": ["beam_cast", "weapon_tip", 0.0, "knockback"],
		"lux_final_spark": ["beam_cast", "weapon_tip", 0.0, "knockback"],
		"lux_prism_dash": ["dash_shoulder_ram", "chest", 15.0, "knockback"],
		"lux_prismatic_drop": ["overhead_slam", "weapon_tip", 0.0, "knockback"],
		# Cyber Blade
		"aim_cyber_twin": ["kunai_throw", "right_hand", 1.5, "light"],
		"aim_cyber_laser": ["beam_cast", "weapon_tip", 0.0, "knockback"],
		"cyber_slash": ["iaido_draw_slash", "weapon_tip", 6.5, "knockback"],
		"cyber_phantom": ["dash_shoulder_ram", "chest", 16.0, "knockback"],
		"cyber_rain": ["beam_cast", "weapon_tip", 0.0, "heavy"],
		# Awakened Transformation Specials (LoL + Original)
		"awk_cyber_plasma3": ["iaido_draw_slash", "weapon_tip", 3.0, "heavy"],
		"awk_cyber_orbital": ["beam_cast", "weapon_tip", 1.0, "knockback"],
		"awk_cyber_dimension": ["iaido_draw_slash", "weapon_tip", 18.0, "knockback"],
		"awk_cyber_overdrive_dash": ["dash_shoulder_ram", "weapon_tip", 17.0, "knockback"],
		"awk_cyber_meteor_rain": ["beam_cast", "weapon_tip", 0.0, "heavy"],
		"awk_gravity_blackhole": ["beam_cast", "left_hand", 0.0, "heavy"],
		"awk_gravity_earthshatter": ["overhead_slam", "weapon_tip", 5.5, "knockback"],
		"awk_gravity_meteor_impact": ["overhead_slam", "weapon_tip", 4.0, "knockback"],
		"awk_gravity_vortex_spin": ["spin_slash_360", "weapon_tip", 12.5, "knockback"],
		"awk_gravity_nebula_drop": ["overhead_slam", "weapon_tip", 4.0, "knockback"],
		"awk_yasuo_crimson_tornado": ["iaido_draw_slash", "weapon_tip", 5.0, "launch"],
		"awk_yasuo_gale_twin": ["rapid_flurry", "weapon_tip", 17.0, "launch"],
		"awk_yasuo_nightbringer_r": ["rapid_flurry", "weapon_tip", 5.0, "ground_bounce"],
		"awk_yasuo_hellfire_dash": ["spin_slash_360", "weapon_tip", 16.5, "launch"],
		"awk_yasuo_sky_rend": ["overhead_slam", "weapon_tip", 6.5, "launch"],
		"awk_leesin_storm_sonic": ["beam_cast", "right_hand", 1.0, "heavy"],
		"awk_leesin_thunder_resonate": ["overhead_slam", "right_hand", 2.0, "knockback"],
		"awk_leesin_storm_rage": ["roundhouse_kick", "right_foot", 7.0, "knockback"],
		"awk_leesin_dragon_rush": ["dash_shoulder_ram", "chest", 16.5, "knockback"],
		"awk_leesin_thunder_drop": ["air_dive_kick", "right_foot", 5.5, "knockback"],
		"awk_zed_galaxy_shuriken": ["kunai_throw", "right_hand", 2.0, "heavy"],
		"awk_zed_shadow_cross": ["spin_slash_360", "weapon_tip", 4.0, "knockback"],
		"awk_zed_galaxy_mark": ["iaido_draw_slash", "weapon_tip", 15.0, "knockback"],
		"awk_zed_nebula_dash": ["dash_shoulder_ram", "chest", 16.5, "knockback"],
		"awk_zed_cosmic_drop": ["overhead_slam", "weapon_tip", 10.0, "knockback"],
		"awk_lux_cosmic_bind": ["beam_cast", "weapon_tip", 2.0, "heavy"],
		"awk_lux_singularity": ["beam_cast", "weapon_tip", 0.0, "knockback"],
		"awk_lux_super_spark": ["beam_cast", "weapon_tip", 0.0, "knockback"],
		"awk_lux_prism_rush": ["dash_shoulder_ram", "chest", 16.0, "knockback"],
		"awk_lux_starlight_drop": ["overhead_slam", "weapon_tip", 0.0, "knockback"],
	}
	return _special_sync_cache


func _ensure_move_motion_sync(mv: Dictionary, mode: String) -> void:
	if mv.is_empty():
		return
	var arch := get_weapon_archetype()
	var wpn_or_hand := "weapon_tip" if arch in ["sword", "dual_sword", "heavy"] else "right_hand"
	if mode == "guard_counter":
		mv["motion_style"] = "spin_slash_360"
		mv["emit_socket"] = wpn_or_hand
		mv["step_in_impulse"] = 6.0
		mv["hit_reaction_kind"] = "knockback"
		return
	if mode == "charge_break":
		mv["motion_style"] = "overhead_slam"
		mv["emit_socket"] = wpn_or_hand
		mv["step_in_impulse"] = 9.5
		mv["hit_reaction_kind"] = "knockback"
		return
	var tbl := _get_special_sync_table()
	if tbl.has(mode):
		var rec: Array = tbl[mode]
		if str(mv.get("motion_style", "")) == "":
			mv["motion_style"] = str(rec[0])
		if str(mv.get("emit_socket", "")) == "":
			mv["emit_socket"] = str(rec[1])
		if float(mv.get("step_in_impulse", -1.0)) < 0.0:
			mv["step_in_impulse"] = float(rec[2])
		if str(mv.get("hit_reaction_kind", "")) == "":
			mv["hit_reaction_kind"] = str(rec[3])
		return
	if str(mv.get("motion_style", "")) == "":
		var mv_id := str(mv.get("id", ""))
		if arch in ["sword", "dual_sword", "heavy"]:
			mv["motion_style"] = "overhead_slam" if mv_id in ["x_chase", "air_x"] else "iaido_draw_slash"
		else:
			mv["motion_style"] = "jab_left" if mv_id == "c1" else ("roundhouse_kick" if mv_id in ["c4", "air_c"] else "cross_right")
	if str(mv.get("emit_socket", "")) == "":
		mv["emit_socket"] = wpn_or_hand
	if float(mv.get("step_in_impulse", -1.0)) < 0.0:
		mv["step_in_impulse"] = 7.0
	if str(mv.get("hit_reaction_kind", "")) == "":
		mv["hit_reaction_kind"] = "knockback" if bool(mv.get("causes_knockdown", false)) else "light"


func _resolve_rig_combo_step() -> int:
	if state != State.ATTACK or _active_move.is_empty():
		return 0
	var move_id := str(_active_move.get("id", ""))
	if (move_id.begins_with("c") or move_id.begins_with("x")) and move_id.length() == 2 and move_id.substr(1).is_valid_int():
		return maxi(0, int(move_id.substr(1)) - 1)
	if _combo_kind == "c":
		var c_len := maxi(1, _get_c_combo_chain().size())
		return (_combo_step + c_len - 1) % c_len
	if _combo_kind == "x":
		var x_len := maxi(1, _get_x_combo_chain().size())
		return (_combo_step + x_len - 1) % x_len
	return 0


func _rig_update_pose(delta: float, st: int, grounded: bool, spd_ratio: float, atk_phase: String, move_id: String, atk_prog: float, arch: String, phase_prog: float) -> void:
	if sd_rig == null:
		return
	_suppress_c_grade_wakeup_capsule()
	if net_client_puppet and _local_emote_net_grace > 0.0:
		_local_emote_net_grace = maxf(0.0, _local_emote_net_grace - delta)
	if active_emote_id != "":
		if is_dead_or_respawning or st in [int(State.STUNNED), int(State.DOWNED), int(State.DEAD)]:
			cancel_emote(false)
		elif not active_emote_is_victory and (st != int(State.IDLE) or not grounded):
			cancel_emote(false)
		else:
			active_emote_elapsed += delta
			var info_em := EMOTE_CATALOG.get_emote(active_emote_id)
			var dur_em := maxf(0.5, float(info_em.get("duration", 2.4)))
			if not bool(info_em.get("loop", true)) and not active_emote_is_victory and active_emote_elapsed >= dur_em:
				cancel_emote()
			else:
				if is_instance_valid(_active_emote_tagline_lbl) and _active_emote_tagline_lbl is Node3D:
					var tag_lbl := _active_emote_tagline_lbl as Node3D
					var tag_off: Vector3 = tag_lbl.get_meta("_emote_tag_offset", Vector3(0.0, EMOTE_TAGLINE_Y_OFFSET, 0.0)) as Vector3
					tag_lbl.global_position.x = global_position.x + tag_off.x
					tag_lbl.global_position.z = global_position.z + tag_off.z
					tag_lbl.global_position.y = clampf(tag_lbl.global_position.y, global_position.y + 2.46, global_position.y + 2.52)
				if sd_rig.has_method("set_contact_fit_target"):
					sd_rig.call("set_contact_fit_target", false)
				if sd_rig.has_method("apply_active_emote"):
					sd_rig.apply_active_emote(active_emote_id, active_emote_elapsed, delta)
				else:
					EMOTE_ANIMATOR.apply_emote_pose(sd_rig, active_emote_id, active_emote_elapsed, delta, body_morph_id)
				if not is_instance_valid(_active_emote_vfx):
					_active_emote_vfx = get_node_or_null(EMOTE_ANIMATOR.EMOTE_VFX_NODE_NAME) as Node3D
				if is_instance_valid(_active_emote_vfx):
					EMOTE_ANIMATOR.update_emote_vfx(_active_emote_vfx, active_emote_elapsed, delta)
				return
	var motion_style := ""
	var rig_combo_step := 0
	var contact_limb := ""
	var hit_zone := ""
	if st == int(State.ATTACK) and not _active_move.is_empty():
		motion_style = str(_active_move.get("motion_style", ""))
		contact_limb = str(_active_move.get("emit_socket", ""))
		hit_zone = str(_active_move.get("hit_zone", ""))
		rig_combo_step = _resolve_rig_combo_step()
	elif st == int(State.GRAB_HOLD):
		motion_style = "grab_throw"

	if sd_rig.has_method("set_active_attack_context"):
		sd_rig.call("set_active_attack_context", contact_limb, hit_zone)
	if sd_rig.has_method("set_contact_fit_target"):
		var has_fit := false
		if st == int(State.ATTACK) and atk_phase in ["active", "recovery"] and not _active_move.is_empty():
			var fit_t: FighterBase = _find_nearest_enemy(2.85)
			if is_instance_valid(fit_t) and not fit_t.is_dead_or_respawning and _can_hit_target_vertically(global_position, fit_t, false, float(_active_move.get("kb_vert", 0.0)), bool(_active_move.get("opens_chase", false))):
				var flat_to_fit := Vector3(fit_t.global_position.x - global_position.x, 0.0, fit_t.global_position.z - global_position.z)
				if flat_to_fit.length_squared() > 0.001 and facing_dir.dot(flat_to_fit.normalized()) >= 0.25:
					var wp: Vector3 = fit_t.sd_rig.get_hit_zone_world_point(hit_zone) if (fit_t.sd_rig != null and fit_t.sd_rig.has_method("get_hit_zone_world_point")) else (fit_t.global_position + Vector3(0.0, 1.0, 0.0))
					var surf: float = 0.14 if body_weapon_id == BODY_MORPH.WEAPON_GLOVES else 0.10
					var min_t_sep: float = 0.56 if body_morph_id == BODY_MORPH.BODY_HEAVY else (0.30 if body_morph_id == BODY_MORPH.BODY_AGILE else 0.34)
					if contact_limb in ["left_hand", "right_hand"] and body_morph_id != BODY_MORPH.BODY_HEAVY:
						min_t_sep = minf(min_t_sep, 0.28)
					if hit_zone == "launcher":
						min_t_sep = minf(min_t_sep, 0.22)
					elif hit_zone == "low":
						min_t_sep = maxf(min_t_sep, 0.58)
					elif motion_style == "knee_strike":
						min_t_sep = maxf(min_t_sep, 0.44)
					sd_rig.call("set_contact_fit_target", atk_phase == "active", wp, surf, contact_limb, fit_t.global_position, min_t_sep)
					has_fit = true
		if not has_fit:
			sd_rig.call("set_contact_fit_target", false)

	if _rig_pose_arg_count < 0:
		_rig_pose_arg_count = 9
		for m in sd_rig.get_method_list():
			if str(m.get("name", "")) == "update_pose":
				_rig_pose_arg_count = (m.get("args", []) as Array).size()
				break

	if _rig_pose_arg_count >= 11:
		sd_rig.call("update_pose", delta, st, grounded, spd_ratio, atk_phase, move_id, atk_prog, arch, phase_prog, motion_style, rig_combo_step)
	else:
		sd_rig.update_pose(delta, st, grounded, spd_ratio, atk_phase, move_id, atk_prog, arch, phase_prog)

func _clear_blade_trails() -> void:
	_trail_active_emitting = false
	_trail_move_id = ""
	_trail_has_prev_primary = false
	_trail_has_prev_secondary = false
	_trail_swing_vel_primary = Vector3.ZERO
	if is_instance_valid(_blade_trail_primary):
		_blade_trail_primary.clear_trail()
	if is_instance_valid(_blade_trail_secondary):
		_blade_trail_secondary.clear_trail()

func _freeze_blade_trails_on_hitstop() -> void:
	if is_instance_valid(_blade_trail_primary) and _blade_trail_primary.is_active():
		_blade_trail_primary.tick(0.0)
	if is_instance_valid(_blade_trail_secondary) and _blade_trail_secondary.is_active():
		_blade_trail_secondary.tick(0.0)

func _resolve_trail_colors() -> Array[Color]:
	var base_col: Color = accessory_cfg.get("color", style_cfg.get("color", Color(0.28, 0.86, 1.0)))
	var p_col := base_col.lightened(0.22)
	var s_col := base_col.lerp(Color(1.0, 0.94, 0.72), 0.32)
	if body_morph_id != "":
		var accent_b: Color = style_cfg.get("accent", s_col) as Color
		return [p_col, accent_b]
	match accessory_id:
		CharacterStyleData.AccessoryId.WIND_KATANA:
			p_col = Color(0.76, 0.26, 1.0) # Enma violet Conqueror Haki
			s_col = Color(0.18, 0.96, 0.56) # Kitetsu / Wado emerald slash
		CharacterStyleData.AccessoryId.CYBER_BLADE:
			if is_awakened:
				p_col = Color(0.24, 0.96, 1.0)
				s_col = Color(1.0, 0.86, 0.26)
		CharacterStyleData.AccessoryId.GRAVITY_HAMMER:
			if is_awakened:
				p_col = Color(0.72, 0.36, 1.0)
				s_col = Color(1.0, 0.84, 0.28)
		CharacterStyleData.AccessoryId.LOL_YASUO:
			if is_awakened:
				p_col = Color(1.0, 0.28, 0.08)
				s_col = Color(1.0, 0.72, 0.20)
		CharacterStyleData.AccessoryId.LOL_LEESIN:
			if is_awakened:
				p_col = Color(0.32, 0.92, 1.0)
				s_col = Color(1.0, 0.86, 0.24)
			else:
				p_col = Color(1.0, 0.74, 0.14)
				s_col = Color(1.0, 0.42, 0.08)
		CharacterStyleData.AccessoryId.LOL_ZED:
			if is_awakened:
				p_col = Color(0.86, 0.22, 1.0)
				s_col = Color(1.0, 0.42, 0.80)
		CharacterStyleData.AccessoryId.LOL_LUX:
			if is_awakened:
				p_col = Color(1.0, 0.94, 0.46)
				s_col = Color(0.88, 0.68, 1.0)
		CharacterStyleData.AccessoryId.RASENGAN_SCROLL:
			if is_awakened:
				p_col = Color(1.0, 0.68, 0.10)
				s_col = Color(1.0, 0.42, 0.06)
			else:
				p_col = Color(0.26, 0.88, 1.0)
				s_col = Color(1.0, 0.64, 0.14)
		CharacterStyleData.AccessoryId.RUBBER_FIST:
			p_col = Color(0.96, 0.16, 0.22)
			s_col = Color(1.0, 0.58, 0.18)
		CharacterStyleData.AccessoryId.NARUTO_ITACHI:
			p_col = Color(0.98, 0.42, 0.10) if is_awakened else Color(0.92, 0.12, 0.16)
			s_col = Color(0.98, 0.76, 0.22)
		CharacterStyleData.AccessoryId.OP_KAIDO:
			p_col = Color(0.84, 0.22, 1.0)
			s_col = Color(1.0, 0.38, 0.22)
	return [p_col, s_col]

# Bare-handed 뚱이 reports archetype "heavy", which drew a fake 1.15m blade ribbon floating past the fist.
func _trail_arch() -> String:
	var arch := get_weapon_archetype()
	if arch in ["sword", "dual_sword", "heavy"] and body_morph_id != "" and body_weapon_id == BODY_MORPH.WEAPON_BARE and held_item_type != FieldItem.ItemType.POWER_BAT:
		return "bare_hand"
	return arch

func _get_active_limb_socket_name(is_secondary: bool = false) -> String:
	var arch := _trail_arch()
	var move_id := str(_active_move.get("id", ""))
	var sock := str(_active_move.get("emit_socket", ""))
	var mstyle := str(_active_move.get("motion_style", ""))

	if is_awakened and accessory_id == CharacterStyleData.AccessoryId.RASENGAN_SCROLL:
		return "left_hand" if is_secondary else "right_hand"

	if arch in ["sword", "dual_sword", "heavy"] or (is_awakened and sd_rig != null and sd_rig._awakening_form in ["susanoo", "kaido_hybrid"]):
		return "left_weapon_tip" if is_secondary else "weapon_tip"

	var is_kick_move := (
		sock == "right_foot" or sock == "left_foot"
		or mstyle in [
			"roundhouse_kick", "air_dive_kick", "sky_kick_launch", "aqua_rising_launch",
			"bounce_axe_slam", "agile_sand_kick", "agile_spin_launch", "bal_bounce_kick",
			"bal_vxc_bounce", "agile_air_kick", "agile_rapid_kick",
		]
		or _special_mode in ["morph_agile_sand_kick", "morph_agile_zx_launch", "morph_agile_kick", "morph_bal_zx_bounce", "morph_bal_dxc_extend", "morph_bal_vxc_extend"]
		or (arch == "fist" and move_id in SDCharacterRig.ATTACK_KICK_IDS)
		or (accessory_id == CharacterStyleData.AccessoryId.LOL_LEESIN and (move_id in ["c3", "c4", "c5", "x2", "d_x", "air_c", "air_x", "aim_leesin_q2", "leesin_dragon_kick", "leesin_resonating_drop"] or move_id.begins_with("awk_z_leesin") or move_id.begins_with("awk_j_z_leesin")))
	)
	if is_kick_move:
		if is_secondary:
			return "right_foot" if sock == "left_foot" else "left_foot"
		return "left_foot" if sock == "left_foot" else "right_foot"

	var primary_left := (sock == "left_hand" or mstyle == "jab_left")
	if is_secondary:
		return "right_hand" if primary_left else "left_hand"
	return "left_hand" if primary_left else "right_hand"

func _get_exact_limb_floor_pos(socket_override: String = "") -> Vector3:
	var floor_y := global_position.y + 0.04
	var sock := socket_override if socket_override != "" else _get_active_limb_socket_name(false)
	if sd_rig != null and sd_rig.has_method("get_limb_bone_pair_world"):
		var pair: Array[Vector3] = sd_rig.get_limb_bone_pair_world(sock)
		if pair.size() >= 2 and pair[1].is_finite():
			var tip_xz := Vector2(pair[1].x - global_position.x, pair[1].z - global_position.z)
			if tip_xz.length() <= 1.65:
				return Vector3(pair[1].x, floor_y, pair[1].z)
	var f := Vector3(facing_dir.x, 0.0, facing_dir.z)
	f = f.normalized() if f.length_squared() > 0.001 else Vector3.FORWARD
	return Vector3(global_position.x + f.x * 0.65, floor_y, global_position.z + f.z * 0.65)

func _sample_trail_segment(is_secondary: bool) -> Array[Vector3]:
	var sock := _get_active_limb_socket_name(is_secondary)
	if sd_rig != null and sd_rig.has_method("get_limb_bone_pair_world"):
		var pair: Array[Vector3] = sd_rig.get_limb_bone_pair_world(sock)
		if pair.size() >= 2 and pair[0].is_finite() and pair[1].is_finite():
			return pair
	var f := Vector3(facing_dir.x, 0.0, facing_dir.z)
	f = f.normalized() if f.length_squared() > 0.001 else Vector3.FORWARD
	var xf := sd_rig.get_attack_emit_transform(sock)
	return [xf.origin - f * 0.20, xf.origin + f * 0.22]

func _update_blade_trails(delta: float) -> void:
	_sample_reach_history(delta)
	if _blade_trail_primary == null or sd_rig == null:
		return
	var move_id := str(_active_move.get("id", ""))
	var in_swing_window := false
	if state == State.ATTACK and not is_dead_or_respawning and not _active_move.is_empty():
		var prog := _compute_current_attack_progress()
		var phase_prog := prog.y
		if _attack_phase == "active":
			in_swing_window = true
		elif _attack_phase == "windup" and phase_prog >= 0.72:
			in_swing_window = true
		elif _attack_phase == "recovery" and phase_prog <= 0.12:
			in_swing_window = true

	if in_swing_window:
		var arch := _trail_arch()
		var mstyle := str(_active_move.get("motion_style", ""))
		var is_two_hand_heavy := (
			mstyle in ["heavy_two_hand_overhead", "heavy_two_hand_swing", "heavy_ground_pound", "heavy_quake_burst", "savage_ground_slam"]
			or _special_mode in ["morph_heavy_zx_pound", "morph_heavy_zxc", "morph_heavy_vxc_slam", "morph_heavy_air_fin", "morph_heavy_hand_clap"]
		)
		var want_dual := (
			arch == "dual_sword"
			or is_two_hand_heavy
			or (is_awakened and accessory_id == CharacterStyleData.AccessoryId.RASENGAN_SCROLL)
			or mstyle == "rapid_flurry"
		)
		var trail_key := move_id + "|" + _special_mode
		if not _trail_active_emitting or _trail_move_id != trail_key:
			var cols := _resolve_trail_colors()
			var move_fx_col: Color = _active_move.get("fx_color", cols[0]) as Color
			var pri_c := cols[0]
			var sec_c := cols[1]
			if body_morph_id == BODY_MORPH.BODY_AGILE:
				pri_c = Color(0.20, 0.88, 1.0).lerp(move_fx_col, 0.28)
				sec_c = Color(0.42, 0.96, 1.0)
			elif body_morph_id == BODY_MORPH.BODY_BALANCED:
				pri_c = Color(1.0, 0.62, 0.18).lerp(move_fx_col, 0.35)
				sec_c = Color(1.0, 0.42, 0.14)
			elif body_morph_id == BODY_MORPH.BODY_HEAVY:
				pri_c = Color(1.0, 0.44, 0.10).lerp(move_fx_col, 0.30)
				sec_c = Color(1.0, 0.68, 0.18)
			var ink := Color(0.05, 0.03, 0.08)
			var is_wpn := arch in ["sword", "dual_sword", "heavy"]
			var width := 0.84 if is_wpn else (1.02 if body_morph_id == BODY_MORPH.BODY_HEAVY else (0.92 if body_morph_id == BODY_MORPH.BODY_BALANCED else 0.86))
			var life := 0.25 if is_wpn else (0.24 if body_morph_id == BODY_MORPH.BODY_HEAVY else 0.21)
			var elem_id := _resolve_move_vfx_element(_active_move, _special_mode)
			_blade_trail_primary.begin_trail(pri_c, ink, width, life, elem_id)
			if want_dual and _blade_trail_secondary != null:
				_blade_trail_secondary.begin_trail(sec_c, ink, width * 0.96, life, elem_id)
			elif _blade_trail_secondary != null:
				_blade_trail_secondary.end_trail()
			_trail_active_emitting = true
			_trail_move_id = trail_key
			_trail_has_prev_primary = false
			_trail_has_prev_secondary = false
			_trail_swing_vel_primary = Vector3.ZERO

		var safe_dt := maxf(delta, 0.008)
		var min_w := 0.36 if arch in ["sword", "dual_sword", "heavy"] else (0.30 if body_morph_id == BODY_MORPH.BODY_HEAVY else (0.25 if body_morph_id == BODY_MORPH.BODY_BALANCED else 0.22))
		var seg0 := _sample_trail_segment(false)
		var vel0 := ((seg0[1] - _trail_prev_tip_primary) / safe_dt) if _trail_has_prev_primary else Vector3.ZERO
		_trail_prev_tip_primary = seg0[1]
		_trail_has_prev_primary = true
		if vel0.length_squared() > 0.25:
			_trail_swing_vel_primary = vel0
		_blade_trail_primary.push_limb_bone_sample(seg0[0], seg0[1], vel0, min_w)
		_blade_trail_primary.tick(delta)

		if want_dual and _blade_trail_secondary != null:
			var seg1 := _sample_trail_segment(true)
			var vel1 := ((seg1[1] - _trail_prev_tip_secondary) / safe_dt) if _trail_has_prev_secondary else Vector3.ZERO
			_trail_prev_tip_secondary = seg1[1]
			_trail_has_prev_secondary = true
			_blade_trail_secondary.push_limb_bone_sample(seg1[0], seg1[1], vel1, min_w * 0.96)
			_blade_trail_secondary.tick(delta)
		elif _blade_trail_secondary != null and _blade_trail_secondary.is_active():
			_blade_trail_secondary.tick(delta)
	else:
		if _trail_active_emitting:
			_trail_active_emitting = false
			_trail_move_id = ""
			_trail_has_prev_primary = false
			_trail_has_prev_secondary = false
			_blade_trail_primary.end_trail()
			if _blade_trail_secondary != null:
				_blade_trail_secondary.end_trail()
		if _blade_trail_primary.is_active():
			_blade_trail_primary.tick(delta)
		if _blade_trail_secondary != null and _blade_trail_secondary.is_active():
			_blade_trail_secondary.tick(delta)


func _get_attack_emit_transform(socket_name: String = "") -> Transform3D:
	var sock := socket_name if socket_name != "" else str(_active_move.get("emit_socket", ""))
	if sock == "":
		sock = "weapon_tip" if get_weapon_archetype() in ["sword", "dual_sword", "heavy"] else "right_hand"
	if sd_rig and sd_rig.has_method("get_attack_emit_transform"):
		var xf: Variant = sd_rig.call("get_attack_emit_transform", sock)
		if xf is Transform3D and (xf as Transform3D).origin.is_finite():
			return xf as Transform3D
	if sd_rig:
		var node_map := {
			"right_hand": "right_hand_attach",
			"left_hand": "left_hand_attach",
			"right_foot": "RightFoot",
			"left_foot": "LeftFoot",
			"weapon_tip": "WeaponTip",
			"mouth": "Mouth",
			"chest": "accessory_torso_attach",
		}
		var n_name := str(node_map.get(sock, ""))
		if n_name != "":
			var node := sd_rig.find_child(n_name, true, false)
			if node is Node3D and (node as Node3D).is_inside_tree():
				var xf_node := (node as Node3D).global_transform
				if sock == "weapon_tip":
					var reach_w := float(style_cfg.get("reach_mult", 1.0)) if style_cfg else 1.0
					var f_w := Vector3(facing_dir.x, 0.0, facing_dir.z).normalized() if facing_dir.length_squared() > 0.001 else Vector3.FORWARD
					return Transform3D(Basis.looking_at(f_w, Vector3.UP), xf_node.origin + f_w * (0.45 * reach_w))
				return xf_node
	var f := Vector3(facing_dir.x, 0.0, facing_dir.z)
	f = f.normalized() if f.length_squared() > 0.001 else Vector3.FORWARD
	var right := f.cross(Vector3.UP).normalized()
	var reach := float(style_cfg.get("reach_mult", 1.0)) if style_cfg else 1.0
	var vis_h := visual_root.scale.y if visual_root else 1.0
	var rig_h := (sd_rig.scale.y if sd_rig else 1.0) * vis_h
	var off := Vector3(0.0, 1.0, 0.0) + f * 0.42
	match sock:
		"right_hand":
			off = Vector3(0.0, 1.05 * rig_h, 0.0) + f * (0.45 * rig_h) + right * (0.22 * rig_h)
		"left_hand":
			off = Vector3(0.0, 1.05 * rig_h, 0.0) + f * (0.45 * rig_h) - right * (0.22 * rig_h)
		"right_foot":
			off = Vector3(0.0, 0.55 * rig_h, 0.0) + f * (0.52 * rig_h) + right * (0.16 * rig_h)
		"left_foot":
			off = Vector3(0.0, 0.55 * rig_h, 0.0) + f * (0.52 * rig_h) - right * (0.16 * rig_h)
		"weapon_tip":
			off = Vector3(0.0, 0.98 * rig_h, 0.0) + f * (0.85 * reach * rig_h)
		"mouth":
			off = Vector3(0.0, 1.42 * rig_h, 0.0) + f * (0.28 * rig_h)
		"chest":
			off = Vector3(0.0, 0.96 * rig_h, 0.0) + f * (0.30 * rig_h)
	return Transform3D(Basis.looking_at(f, Vector3.UP), global_position + off)


func _apply_rig_hit_reaction(kind: String, world_hit_dir: Vector3, intensity: float, advance_seq: bool = true) -> void:
	hit_reaction_kind = kind
	if advance_seq:
		hit_reaction_seq += 1
	if sd_rig == null or not sd_rig.has_method("set_hit_reaction"):
		return
	var wdir := world_hit_dir.normalized() if world_hit_dir.length_squared() > 0.0001 else -facing_dir
	var local_dir := sd_rig.global_transform.basis.inverse() * wdir
	local_dir = local_dir.normalized() if local_dir.length_squared() > 0.0001 else Vector3.BACK
	sd_rig.call("set_hit_reaction", kind, local_dir, clampf(intensity, 0.1, 2.0))
	if sd_rig.has_method("sync_hit_seq"):
		sd_rig.call("sync_hit_seq", hit_reaction_seq)
	# Contract #3 (<= 1-tick hit-reaction sync): Snap victim rig into the new impact reaction IMMEDIATELY
	# so hitstop freezes on the exact contact pose (body_crumple/kneel/light/launch) instead of pre-hit pose!
	if advance_seq and is_inside_tree():
		_rig_update_pose(0.016, int(state), is_grounded_for_hit_reaction(), 0.0, "", "", 0.0, get_weapon_archetype(), 0.0)


func get_hit_state() -> int:
	return int(hit_state)


func get_otg_window_ratio() -> float:
	var max_otg := HEAVY_OTG_PICKUP_WINDOW_SEC if (is_instance_valid(_last_attacker) and _last_attacker.body_morph_id == BODY_MORPH.BODY_HEAVY) else OTG_PICKUP_WINDOW_SEC
	if hit_state != HitState.DOWNED_OTG_PICKUP or max_otg <= 0.0:
		return 0.0
	return clampf(_otg_window_timer / max_otg, 0.0, 1.0)


func is_wakeup_invulnerable() -> bool:
	return (
		wakeup_invincible_timer > 0.0
		or state == State.WAKEUP_ROLL
		or (state == State.DOWNED and hit_state == HitState.HARD_KNOCKDOWN)
	)


func get_bound_compress_ratio() -> float:
	if hit_state != HitState.GROUND_BOUNCE or _bound_compress_timer <= 0.0 or BOUND_COMPRESS_HOLD_SEC <= 0.0:
		return 0.0
	return clampf(_bound_compress_timer / BOUND_COMPRESS_HOLD_SEC, 0.0, 1.0)


func get_hit_state_color(hs: int = -1) -> Color:
	var target_hs: int = int(hit_state) if hs < 0 else hs
	match target_hs:
		int(HitState.STAGGER):
			return HIT_STATE_COLOR_STAGGER
		int(HitState.AIRBORNE_LAUNCH):
			return HIT_STATE_COLOR_AIRBORNE
		int(HitState.GROUND_BOUNCE):
			return HIT_STATE_COLOR_BOUNCE
		int(HitState.DOWNED_OTG_PICKUP):
			return HIT_STATE_COLOR_OTG
		int(HitState.HARD_KNOCKDOWN):
			return HIT_STATE_COLOR_HARD_KD
		_:
			return Color.WHITE


func _get_hit_state_vfx_controller() -> Node:
	return _ensure_hit_state_vfx_binding()


func _ensure_hit_state_vfx_binding() -> Node:
	if not _hit_state_vfx_bound:
		if not hit_state_entered.is_connected(_on_self_hit_state_entered):
			hit_state_entered.connect(_on_self_hit_state_entered)
		_hit_state_vfx_bound = true
	var host: Node = null
	if vfx_parent != null and is_instance_valid(vfx_parent) and vfx_parent.is_inside_tree():
		host = vfx_parent
	elif get_parent() != null and is_instance_valid(get_parent()) and get_parent().is_inside_tree():
		host = get_parent()
	elif is_inside_tree():
		host = self
	if host == null:
		return null
	return HIT_STATE_VFX_SCRIPT.get_or_create(host)


func _on_self_hit_state_entered(hs: int, world_pos: Vector3, hit_normal: Vector3, meta: Dictionary) -> void:
	var ctrl := _ensure_hit_state_vfx_binding()
	if ctrl == null:
		return
	var enriched := meta.duplicate()
	enriched["victim_rig"] = sd_rig
	enriched["floor_y"] = maxf(global_position.y, 0.0)
	if not enriched.has("color"):
		enriched["color"] = enriched.get("vfx_color", get_hit_state_color(hs))
	if str(enriched.get("hit_kind", "")) == "otg_lift":
		ctrl.call("on_otg_pickup_landed", self, world_pos, hit_normal)
	ctrl.call("on_hit_state_entered", hs, world_pos, hit_normal, enriched, self)


func _clear_hit_state() -> void:
	hit_state = HitState.NONE
	hit_state_sub_kind = ""
	_otg_window_timer = 0.0
	_bound_compress_timer = 0.0
	_bound_rebound_pending = false
	_bounce_rebound_active = false
	_force_hard_kd_on_land = false
	_air_takeoff_grace_frames = 0
	if _was_otg_ring_synced:
		_was_otg_ring_synced = false
		var ctrl := _ensure_hit_state_vfx_binding()
		if ctrl != null:
			ctrl.call("clear_otg_ring", self)


func _enter_hit_state(
	new_hs: HitState,
	world_pos: Vector3,
	hit_normal: Vector3,
	sub_kind: String = "",
	extra_meta: Dictionary = {}
) -> void:
	hit_state = new_hs
	hit_state_sub_kind = sub_kind
	if new_hs == HitState.NONE:
		return
	var norm := hit_normal.normalized() if hit_normal.length_squared() > 0.0001 else Vector3.UP
	var meta: Dictionary = {
		"hit_kind": sub_kind if sub_kind != "" else hit_reaction_kind,
		"is_otg_open": (new_hs == HitState.DOWNED_OTG_PICKUP),
		"archetype": body_morph_id if body_morph_id != "" else "legacy",
		"bounce_index": _victim_jw_bounce_count,
		"otg_duration": OTG_PICKUP_WINDOW_SEC if (new_hs == HitState.DOWNED_OTG_PICKUP) else 0.0,
		"vfx_color": get_hit_state_color(int(new_hs)),
	}
	for k in extra_meta.keys():
		meta[k] = extra_meta[k]
	_ensure_hit_state_vfx_binding()
	hit_state_entered.emit(int(new_hs), world_pos, norm, meta)


func _enter_downed_state(force_hard: bool, impact_pos: Vector3) -> void:
	var was_ips_forced := _victim_ips_kd_forced
	var use_hard := force_hard or was_ips_forced or _down_otg_used or _force_hard_kd_on_land or _down_hit_recovery
	_pending_knockdown = false
	_pending_ground_bounce = false
	_ground_bounce_done = false
	_bound_compress_timer = 0.0
	_bound_rebound_pending = false
	_bounce_rebound_active = false
	_air_takeoff_grace_frames = 0
	_dragon_kick_bowling_timer = 0.0
	velocity.y = 0.0
	state = State.DOWNED
	hit_reaction_kind = "downed"
	if _down_hit_recovery:
		_hitstun_timer = 0.35
		_ukemi_timer = 0.0
		_otg_window_timer = 0.0
		_down_otg_used = true
		_force_hard_kd_on_land = false
		_reset_victim_combo_state(true)
		_enter_hit_state(HitState.HARD_KNOCKDOWN, impact_pos, Vector3.UP, "hard_knockdown", {"is_otg_open": false, "otg_duration": 0.0})
	elif use_hard:
		_hitstun_timer = HARD_KD_FLOOR_DURATION + HARD_KD_WAKEUP_DURATION
		_ukemi_timer = UKEMI_WINDOW
		_otg_window_timer = 0.0
		_down_otg_used = true
		_force_hard_kd_on_land = false
		_reset_victim_combo_state(true)
		_enter_hit_state(HitState.HARD_KNOCKDOWN, impact_pos, Vector3.UP, "hard_knockdown", {"is_otg_open": false, "otg_duration": 0.0})
	else:
		var otg_dur := HEAVY_OTG_PICKUP_WINDOW_SEC if (is_instance_valid(_last_attacker) and _last_attacker.body_morph_id == BODY_MORPH.BODY_HEAVY) else OTG_PICKUP_WINDOW_SEC
		_otg_window_timer = otg_dur
		_hitstun_timer = otg_dur + HARD_KD_WAKEUP_DURATION
		_ukemi_timer = 0.0
		_down_otg_used = false
		_force_hard_kd_on_land = false
		invincible_timer = 0.0
		wakeup_invincible_timer = 0.0
		_set_invincible_visual(false)
		_enter_hit_state(HitState.DOWNED_OTG_PICKUP, impact_pos, Vector3.UP, "downed", {"is_otg_open": true, "otg_duration": otg_dur})
	if is_instance_valid(vfx_parent):
		# #10 Restraint: low-altitude outer dust & OTG mint pulse ring are driven by HitStateVfxController
		SfxHelper.play(vfx_parent, "ground_bounce", -8.0, 0.88)
	if camera_rig:
		camera_rig.add_shake(0.24)

const _RIG_MORPH_FORBIDDEN_IP_TOKENS: PackedStringArray = [
	"고무고무", "고무", "기어", "니카", "스사노오", "야타", "토츠카", "아마테라스", "츠쿠요미",
	"만화경", "이타치", "사스케", "치도리", "기린", "나선환", "나선", "구미", "미수옥", "차크라",
	"나루토", "신라천정", "만상천인", "지폭천성", "페인", "윤회안", "보로브레스", "보로", "청룡",
	"뇌명팔괘", "라그나로크", "라그나라쿠", "카이도", "카무사리", "패왕", "샹크스", "사황", "샴블즈", "택트", "텍트", "TAKT",
	"감마 나이프", "라디오 나이프", "로우", "ROOM", "야스오", "강철폭풍", "강철 폭풍", "최후의 숨결", "바람장막",
	"리신", "리 신", "음파", "공명의 일격", "용의 분노", "제드", "죽음의 표식", "럭스", "최후의 섬광",
	"아카이누", "명구", "대분화", "아오키지", "아이스 에이지", "키자루", "야사카니", "조로", "루피",
	# 아래 토큰은 정원 패치(d7be20d)로 fighter_base.gd 가 교체되며 빠졌던 것을 2f09ee2 기준으로 복구한 차단 목록이다.
	# 차단용 목록일 뿐 콘텐츠가 아니다. 줄이지 말 것(tests/verify_challenge_mode.gd 가 개수 하한을 검사한다).
	"삼도류", "구도류", "일도류", "번뇌봉", "삼천세계", "일대삼천", "아수라", "일무은", "망자희", "마구라", "마구섬", "사자의 노래", "사자 노래",
	"앰퓨테이트", "키코쿠", "아네스테시아", "아네스시어", "카운터 쇼크", "인젝션", "Injection", "쇼크 빌레", "쇼크 윌리", "펑크처 빌레",
	"그리폰", "신피", "적패", "팔재계", "대위덕", "강삼제", "화룡대거", "인수형",
	"화권", "대염제", "염제", "염계", "부지화", "화달마", "화총", "유성화산", "견교홍련",
	"아이스 타임", "파르티잔", "페잔트 벡", "아이스 사벨", "천총운검", "팔척경",
	"호화구", "카라스", "카구츠치", "뇌절", "비뢰신", "구도옥", "수라도",
	"Last Breath", "어둠의 인도자", "Sonic Wave", "Resonating Strike", "Dragon's Rage", "폭풍용",
	"Death Mark", "살아있는 그림자", "은하계 학살자", "Final Spark", "파이널 스파크", "광휘의 특이점", "빛의 속박",
	"무라쿠모기리", "흔들흔들",
]

func _has_rig_body_morph() -> bool:
	return sd_rig != null and str(sd_rig.get("_body_morph_id")) != ""

static func _sanitize_rig_morph_callout(raw_text: String, slot_key: String = "", is_awk: bool = false) -> String:
	var has_forbidden := false
	for tok in _RIG_MORPH_FORBIDDEN_IP_TOKENS:
		if raw_text.contains(tok):
			has_forbidden = true
			break
	if not has_forbidden and raw_text.strip_edges() != "":
		return raw_text
	if is_awk:
		match slot_key:
			"a_x":
				return "[각성] 오버드라이브 초필살기!!"
			"a_b":
				return "[각성] 오버드라이브 파쇄격!"
			"d_x":
				return "[각성] 오버드라이브 돌진격!"
			"j_x":
				return "[각성] 오버드라이브 공중강습!"
			_:
				return "[각성] 오버드라이브 강습!"
	match slot_key:
		"a_x":
			return "오버드라이브 피니시!!"
		"a_b":
			return "오버드라이브 강타!"
		"d_x":
			return "오버드라이브 돌진!"
		"j_x":
			return "오버드라이브 낙하격!"
		_:
			return "오버드라이브 일격!"

func try_activate_awakening() -> bool:
	if active_emote_id != "" and not active_emote_is_victory:
		cancel_emote()
	# Wave 22: Disable Awakening completely in 3-Body mode until basic combat & weapon morphs are finalized
	if body_morph_id != "" or is_dead_or_respawning:
		return false
	if not (state in [State.IDLE, State.MOVE, State.AIMING, State.DASH, State.BRAKE, State.GUARD]):
		return false

	var has_rig_morph: bool = (sd_rig != null and str(sd_rig.get("_body_morph_id")) != "")

	# Stage 2 Ultimate Awakening (Legacy IP heroes ONLY — NEVER leak onto 3-Body / PVE rig-morph enemies!)
	if is_awakened:
		if body_morph_id != "" or has_rig_morph:
			return false
		if awakening_stage >= 2 or _awakening_stage_lock > 0.0:
			return false
		var s2: Dictionary = RIG_DISPATCHER.get_stage2_awakening_info(int(accessory_id))
		if s2.is_empty():
			return false
		var s2_form: String = str(s2.get("form", "kaido_hybrid"))
		var s2_title: String = str(s2.get("title", "2단계 최종 각성!!"))
		var s2_col: Color = s2.get("color", Color(0.58, 0.18, 0.98))
		awakening_stage = 2
		awakening_timer = float(s2.get("duration", 16.0)) + pve_awk_dur_bonus
		awakening_gauge = 100.0
		_awakening_stage_lock = 0.45
		invincible_timer = maxf(invincible_timer, 0.70)
		hp = minf(max_hp, hp + max_hp * 0.10)
		mp = minf(max_mp, mp + 12.0)
		if sd_rig:
			sd_rig.set_awakening_form(s2_form, s2_col, int(accessory_id))
			sd_rig.scale = Vector3.ONE * sd_rig.get_awakening_rig_scale()
		VfxHelper.spawn_flame_pillar(vfx_parent, global_position, 5.4, 1.75, s2_col, 0.56)
		VfxHelper.spawn_shockwave_ring(vfx_parent, global_position + Vector3(0.0, 0.2, 0.0), s2_col, 0.5, 6.8, 0.40)
		VfxHelper.spawn_haki_lightning(vfx_parent, global_position + Vector3(0.0, 1.1, 0.0), 5.0, 10, 0.52)
		VfxHelper.spawn_floating_text(vfx_parent, global_position + Vector3(0.0, 2.55, 0.0), "⚡ " + s2_title, s2_col, 1.50)
		SfxHelper.play(vfx_parent, "awakening_stage2", -2.5, 1.0)
		if camera_rig:
			camera_rig.add_shake(0.82)
			camera_rig.add_fov_punch(6.8)
			camera_rig.kick_fov(-4.5, 0.26)
			camera_rig.set_dramatic_focus(global_position, 0.42, 0.36)
			camera_rig.trigger_impact_frame(3, s2_col, 0.28)
		stats_changed.emit()
		return true

	if awakening_used_this_round and not training_infinite_mp:
		return false

	if awakening_gauge < 100.0 and not training_infinite_mp:
		return false

	var form_id: String
	var a_title: String
	var a_col: Color
	if body_morph_id != "" or has_rig_morph:
		form_id = "core_aura"
		a_title = str(style_cfg.get("awk_title", "오버드라이브 각성!!")) if body_morph_id != "" else "오버드라이브 각성!!"
		a_col = (style_cfg.get("awk_color", accessory_cfg.get("color", Color.GOLD)) if body_morph_id != "" else accessory_cfg.get("color", Color(1.0, 0.42, 0.16))) as Color
	else:
		var info := CharacterStyleData.get_awakening_info(accessory_id)
		form_id = str(info.get("form", "haki_emperor"))
		a_title = str(info.get("title", "각성 변신!!"))
		a_col = info.get("color", accessory_cfg.get("color", Color.GOLD))

	is_awakened = true
	if not training_infinite_mp:
		awakening_used_this_round = true
	awakening_stage = 1
	_awakening_stage_lock = 0.35
	awakening_timer = AWAKENING_DURATION + pve_awk_dur_bonus
	awakening_gauge = 100.0
	invincible_timer = maxf(invincible_timer, 0.65)
	hp = minf(max_hp, hp + max_hp * 0.15)
	mp = minf(max_mp, mp + 15.0)

	if sd_rig:
		sd_rig.set_awakening_form(form_id, a_col, int(accessory_id))
		sd_rig.scale = Vector3.ONE * sd_rig.get_awakening_rig_scale()

	VfxHelper.spawn_flame_pillar(vfx_parent, global_position, 4.6, 1.45, a_col, 0.50)
	VfxHelper.spawn_shockwave_ring(vfx_parent, global_position + Vector3(0.0, 0.2, 0.0), a_col, 0.5, 5.8, 0.36)
	VfxHelper.spawn_haki_lightning(vfx_parent, global_position + Vector3(0.0, 1.0, 0.0), 4.2, 8, 0.45)
	var hint_s2 := " ([Q] 2차 변신!)" if (body_morph_id == "" and not has_rig_morph and not RIG_DISPATCHER.get_stage2_awakening_info(int(accessory_id)).is_empty()) else ""
	VfxHelper.spawn_floating_text(vfx_parent, global_position + Vector3(0.0, 2.35, 0.0), "⚡ " + a_title + hint_s2, a_col, 1.45)
	SfxHelper.play(vfx_parent, "awakening", -3.0, 1.0)
	if camera_rig:
		camera_rig.add_shake(0.68)
		camera_rig.add_fov_punch(5.5)
		camera_rig.kick_fov(-3.6, 0.22)
		camera_rig.set_dramatic_focus(global_position, 0.38, 0.32)
		camera_rig.trigger_impact_frame(2, a_col, 0.22)
	stats_changed.emit()
	return true

func _end_awakening() -> void:
	is_awakened = false
	awakening_stage = 0
	awakening_timer = 0.0
	_awakening_stage_lock = 0.0
	if sd_rig:
		sd_rig.scale = Vector3.ONE
		sd_rig.set_awakening_form("")
	stats_changed.emit()

func _get_body_personal_radius() -> float:
	if body_morph_id == BODY_MORPH.BODY_HEAVY:
		return 0.65
	if body_morph_id == BODY_MORPH.BODY_AGILE:
		return 0.40
	return 0.47

func is_grounded_for_hit_reaction() -> bool:
	if absf(velocity.y) > 1.15:
		return false
	var has_phys_space := is_inside_tree() and PhysicsServer3D.body_get_space(get_rid()).is_valid()
	if not is_on_floor():
		if _airborne_time > 0.025 or absf(_prev_frame_vy) > 1.35:
			return false
		if has_phys_space:
			return test_move(global_transform, Vector3(0.0, -0.18, 0.0))
		return false
	# Verify real floor/platform/stair collider contact directly beneath the capsule at ANY world elevation
	# (0m main arena, 0.36m/0.72m stairs, 1.40m/1.44m dais platforms — ZERO world-Y hardcoding!).
	if has_phys_space and not test_move(global_transform, Vector3(0.0, -0.18, 0.0)):
		return false
	return true

func _apply_soft_body_separation(delta: float) -> void:
	# Tactile solid fighter spacing (skipped during chase/grab/dash-through specials or active vertical launches)
	if state in [State.CHASE_DASH, State.GRAB_HOLD, State.DOWNED, State.DEAD] or velocity.y > 1.8:
		return
	if state == State.ATTACK and _special_mode in ["flame_rush", "cyber_phantom", "shanks_kamusari", "aim_law_radio", "aim_yasuo_e", "aim_leesin_q2", "yasuo_last_breath", "dash_attack"]:
		return
	var self_rad := _get_body_personal_radius()
	for node in get_tree().get_nodes_in_group("fighters"):
		if node == self or not is_instance_valid(node):
			continue
		var other := node as FighterBase
		if other == null or other.is_dead_or_respawning or other.state in [State.GRAB_HOLD, State.DEAD] or other.velocity.y > 1.8:
			continue
		if not is_on_floor() and not other.is_on_floor():
			continue
		if absf(global_position.y - other.global_position.y) > 1.2:
			continue
		var diff := global_position - other.global_position
		diff.y = 0.0
		var dist := diff.length()
		var min_dist := self_rad + other._get_body_personal_radius()
		if other.state == State.DOWNED:
			min_dist *= 0.88
		if dist < min_dist and dist > 0.001:
			var push_dir := diff / dist
			var overlap := min_dist - dist
			var push_amt := minf(overlap, overlap * 13.5 * delta + 0.012)
			global_position.x += push_dir.x * push_amt
			global_position.z += push_dir.z * push_amt

func _process_state(delta: float) -> void:
	guard_shield.visible = (state == State.GUARD)

	match state:
		State.IDLE, State.MOVE:
			if _just_frame_armed and _just_frame_cancel_grace <= 0.0:
				_just_frame_armed = false
			# Authentic GetAmped Z-Aim: holding Z enters stationary AIMING stance; direction keys move the 3D aim cursor!
			if _is_aiming() and is_on_floor():
				state = State.AIMING
				velocity.x = move_toward(velocity.x, knockback_vel.x, GROUND_STOP_DECEL * delta)
				velocity.z = move_toward(velocity.z, knockback_vel.z, GROUND_STOP_DECEL * delta)
				move_and_slide()
				return
			var move_vec := _get_desired_move_vector()
			if _is_dash_held() and is_on_floor() and move_vec.length_squared() > 0.01:
				start_dash()
				return
			var move_speed: float = BASE_SPEED * get_speed_mult() * (_air_dash_momentum if not is_on_floor() else 1.0)
			if move_vec.length_squared() > 0.01:
				var input_mag := clampf(move_vec.length(), 0.0, 1.0)
				var desired_flat := move_vec.normalized() * (move_speed * input_mag)
				if is_on_floor():
					velocity.x = move_toward(velocity.x, desired_flat.x + knockback_vel.x, GROUND_TURN_ACCEL * delta)
					velocity.z = move_toward(velocity.z, desired_flat.z + knockback_vel.z, GROUND_TURN_ACCEL * delta)
				else:
					velocity.x = desired_flat.x + knockback_vel.x
					velocity.z = desired_flat.z + knockback_vel.z
				facing_dir = move_vec.normalized()
				state = State.MOVE
			else:
				if is_on_floor():
					velocity.x = move_toward(velocity.x, knockback_vel.x, GROUND_STOP_DECEL * delta)
					velocity.z = move_toward(velocity.z, knockback_vel.z, GROUND_STOP_DECEL * delta)
				else:
					velocity.x = knockback_vel.x
					velocity.z = knockback_vel.z
				state = State.IDLE
			move_and_slide()

		State.AIMING:
			velocity.x = move_toward(velocity.x, knockback_vel.x, GROUND_STOP_DECEL * delta)
			velocity.z = move_toward(velocity.z, knockback_vel.z, GROUND_STOP_DECEL * delta)
			move_and_slide()
			if not _is_aiming() or not is_on_floor():
				state = State.IDLE

		State.DASH:
			_process_dash_state(delta)

		State.BRAKE:
			var move_vec := _get_desired_move_vector()
			if _is_dash_held() and is_on_floor() and not _is_aiming() and move_vec.length_squared() > 0.01:
				start_dash()
				return
			# Cancel brake immediately on ANY directional move input so extended 0.18s brake never feels sticky
			if is_on_floor() and move_vec.length_squared() > 0.01:
				facing_dir = move_vec.normalized()
				state = State.MOVE
				var turn_spd := BASE_SPEED * get_speed_mult()
				velocity.x = move_toward(velocity.x, facing_dir.x * turn_spd + knockback_vel.x, GROUND_TURN_ACCEL * delta)
				velocity.z = move_toward(velocity.z, facing_dir.z * turn_spd + knockback_vel.z, GROUND_TURN_ACCEL * delta)
				move_and_slide()
				return
			_state_timer -= delta
			velocity.x = move_toward(velocity.x, knockback_vel.x, GROUND_STOP_DECEL * delta)
			velocity.z = move_toward(velocity.z, knockback_vel.z, GROUND_STOP_DECEL * delta)
			move_and_slide()
			if _state_timer <= 0.0:
				state = State.IDLE

		State.CHARGING:
			_charge_elapsed += delta
			velocity.x = knockback_vel.x
			velocity.z = knockback_vel.z
			var mv := _get_desired_move_vector()
			if mv.length_squared() > 0.01:
				facing_dir = facing_dir.lerp(mv.normalized(), clampf(delta * 10.0, 0.0, 1.0)).normalized()
			move_and_slide()
			# Wave 20: Unmistakable early telegraph while holding X >= 150ms (60~120ms short X tap never triggers telegraph!)
			if not _charge_telegraph_spawned and _charge_elapsed >= 0.15 and body_morph_id != "" and is_instance_valid(vfx_parent):
				_charge_telegraph_spawned = true
				if body_morph_id == BODY_MORPH.BODY_HEAVY:
					VfxHelper.spawn_ground_telegraph(vfx_parent, global_position + facing_dir * 1.35, 3.55, Color(1.0, 0.36, 0.08), 0.78)
					VfxHelper.spawn_burst(vfx_parent, global_position + Vector3(0.0, 2.05, 0.0), Color(1.0, 0.62, 0.14), 0.32, 1.65, 0.24)
				elif body_morph_id == BODY_MORPH.BODY_BALANCED:
					VfxHelper.spawn_ground_telegraph(vfx_parent, global_position + facing_dir * 1.15, 2.75, Color(0.98, 0.28, 0.20), 0.72)
				else:
					VfxHelper.spawn_shockwave_ring_exact(vfx_parent, global_position + Vector3(0.0, 0.14, 0.0), Color(0.24, 0.94, 1.0), 2.15, 0.32)
			if not _charge_ready_pinged and _charge_elapsed >= CHARGE_BREAK_TIME:
				_charge_ready_pinged = true
				if body_morph_id == BODY_MORPH.BODY_HEAVY:
					VfxHelper.spawn_shockwave_ring_exact(vfx_parent, global_position + facing_dir * 1.35 + Vector3(0.0, 0.16, 0.0), Color(1.0, 0.48, 0.10), 3.45, 0.26)
					VfxHelper.spawn_floating_text(vfx_parent, global_position + Vector3(0.0, 2.00, 0.0), "D꾹 MAX!", Color(1.0, 0.74, 0.16), 0.78)
				elif body_morph_id == BODY_MORPH.BODY_AGILE:
					VfxHelper.spawn_rising_launch_vortex(vfx_parent, global_position, Color(0.24, 0.94, 1.0), 0.85)
					VfxHelper.spawn_floating_text(vfx_parent, global_position + Vector3(0.0, 2.00, 0.0), "D꾹 MAX!", Color(0.28, 0.95, 1.0), 0.78)
				elif body_morph_id == BODY_MORPH.BODY_BALANCED:
					VfxHelper.spawn_bounce_ring(vfx_parent, global_position + facing_dir * 1.1, Color(1.0, 0.42, 0.18), 2.55)
					VfxHelper.spawn_floating_text(vfx_parent, global_position + Vector3(0.0, 2.00, 0.0), "D꾹 MAX!", Color(1.0, 0.74, 0.22), 0.78)
				else:
					VfxHelper.spawn_shockwave_ring(vfx_parent, global_position + Vector3(0.0, 0.85, 0.0), Color(1.0, 0.85, 0.2), 0.35, 2.8, 0.22)
					VfxHelper.spawn_haki_lightning(vfx_parent, global_position + Vector3(0.0, 0.95, 0.0), 2.4, 5, 0.32)
				SfxHelper.play(vfx_parent, "charge", -7.0)
			if _charge_elapsed >= 1.15:
				# Authentic Lost Saga D-hold auto-unleash at max charge (zero 3s charge stall!)
				release_charge_strong()
			if _charge_elapsed >= CHARGE_MAX_TIME:
				release_charge_strong()

		State.GRAB_HOLD:
			_state_timer -= delta
			velocity.x = knockback_vel.x
			velocity.z = knockback_vel.z
			var mv := _get_desired_move_vector()
			if mv.length_squared() > 0.01:
				facing_dir = mv.normalized()
			move_and_slide()
			if is_instance_valid(_grabbed_target) and not _grabbed_target.is_dead_or_respawning:
				_grabbed_target.global_position = global_position + Vector3(0.0, 1.55, 0.0) + facing_dir * 0.25
				_grabbed_target.velocity = Vector3.ZERO
				_grabbed_target.knockback_vel = Vector3.ZERO
			if _state_timer <= 0.0:
				_release_grab_throw()

		State.GUARD:
			_just_frame_armed = false
			velocity.x = move_toward(velocity.x, knockback_vel.x, GROUND_STOP_DECEL * delta)
			velocity.z = move_toward(velocity.z, knockback_vel.z, GROUND_STOP_DECEL * delta)
			move_and_slide()
			if not _is_guard_held():
				state = State.IDLE

		State.STUNNED:
			_hitstun_timer -= delta
			if _wall_splat_stick_timer > 0.0:
				_wall_splat_stick_timer = maxf(0.0, _wall_splat_stick_timer - delta)
				velocity = Vector3.ZERO
				knockback_vel = Vector3.ZERO
				move_and_slide()
				if _wall_splat_stick_timer <= 0.0:
					var peel_d := _wall_splat_peel_dir if _wall_splat_peel_dir.length_squared() > 0.01 else facing_dir
					var peel_spd := 4.6 if _wall_splat_entry_spd >= 30.0 else 2.6
					knockback_vel = peel_d * peel_spd
					velocity.y = 5.4
					_pending_knockdown = true
					_air_takeoff_grace_frames = 2
					_hitstun_timer = maxf(_hitstun_timer, 1.05)
					_airborne_chase_grace_timer = maxf(_airborne_chase_grace_timer, 0.36)
				return
			# 2-Stage GROUND_BOUNCE Phase A (floor compression hold) -> Phase B (readable rebound arc!)
			if _bound_rebound_pending:
				velocity.x = knockback_vel.x * 0.25
				velocity.z = knockback_vel.z * 0.25
				velocity.y = 0.0
				move_and_slide()
				if _bound_compress_timer <= 0.0:
					_bound_rebound_pending = false
					_bounce_rebound_active = true
					_pending_knockdown = true
					_air_takeoff_grace_frames = 2
					velocity.y = clampf(_bound_rebound_vy, 9.0, 11.8)
					_hitstun_timer = maxf(_hitstun_timer, 0.96)
					hit_state_sub_kind = "bounce_rebound"
					move_and_slide()
				return
			var pre_kb := knockback_vel
			var pre_vy := velocity.y
			var was_airborne := not is_on_floor()
			velocity.x = knockback_vel.x
			velocity.z = knockback_vel.z
			move_and_slide()
			if _air_takeoff_grace_frames > 0:
				_air_takeoff_grace_frames -= 1
			_check_wall_bounce(pre_kb)
			if _wall_splat_stick_timer > 0.0:
				return
			if _dragon_kick_bowling_timer > 0.0:
				_dragon_kick_bowling_timer = maxf(0.0, _dragon_kick_bowling_timer - delta)
				var kb_flat_spd := Vector2(knockback_vel.x, knockback_vel.z).length()
				if kb_flat_spd >= 7.5 and is_instance_valid(_dragon_kick_kicker):
					var fly_dir := Vector3(knockback_vel.x, 0.0, knockback_vel.z).normalized()
					for node in get_tree().get_nodes_in_group("fighters").duplicate():
						if node == self or node == _dragon_kick_kicker or not is_instance_valid(node):
							continue
						if _dragon_kick_kicker.is_allied_with(node):
							continue
						var byst := node as FighterBase
						if byst == null or byst.is_dead_or_respawning:
							continue
						var bid := byst.get_instance_id()
						if _dragon_kick_hit_ids.has(bid):
							continue
						if global_position.distance_to(byst.global_position) <= 1.65:
							_dragon_kick_hit_ids.append(bid)
							byst.receive_hit(_dragon_kick_kicker, 5.5, fly_dir, 17.5, 6.2, 0.85, Color(0.58, 0.95, 1.0), true, true, false, false, 8.0, true)
							var b_fx := byst.global_position + Vector3(0.0, 0.9, 0.0)
							VfxHelper.spawn_shockwave_ring(vfx_parent, b_fx, Color(0.58, 0.95, 1.0), 0.35, 3.8, 0.24)
							VfxHelper.spawn_burst(vfx_parent, b_fx, Color(0.62, 0.96, 1.0), 0.45, 3.0, 0.24)
							var bowl_txt := "폭풍 충격 연쇄 충돌!" if (_dragon_kick_kicker.body_morph_id != "" or _dragon_kick_kicker._has_rig_body_morph()) else "용의 분노 연쇄 충돌!"
							VfxHelper.spawn_floating_text(vfx_parent, byst.global_position + Vector3(0.0, 2.2, 0.0), bowl_txt, Color(0.58, 0.96, 1.0), 1.05)
							SfxHelper.play(vfx_parent, "hit_heavy", -5.0, 1.02)

			# Tekken 7 Screw Spin -> Supine Feet-Up Slide transition upon floor touch!
			if _pending_screw_slide and is_on_floor() and (was_airborne or pre_vy <= -0.4):
				_pending_screw_slide = false
				_screw_slide_timer = SCREW_SLIDE_WINDOW_SEC
				_pending_knockdown = false
				_state_stuck_timer = 0.0
				var weight_k_s := clampf(float(style_cfg.get("kb_taken_mult", 1.0)), 0.75, 1.15)
				var s_dir := _screw_slide_dir if _screw_slide_dir.length_squared() > 0.01 else -facing_dir
				knockback_vel = s_dir * (SCREW_SLIDE_INIT_SPEED * weight_k_s)
				velocity.y = 0.0
				_hitstun_timer = maxf(_hitstun_timer, SCREW_SLIDE_WINDOW_SEC + 0.08)
				_apply_rig_hit_reaction("screw_slide", s_dir, 1.15)
				VfxHelper.spawn_dust(vfx_parent, global_position, 5)
				VfxHelper.spawn_floating_text(vfx_parent, global_position + Vector3(0.0, 1.95, 0.0), "SCREW!!", Color(0.36, 0.96, 1.0), 0.92)
				SfxHelper.play(vfx_parent, "ground_bounce", -5.5, 1.12)
				return

			if _screw_slide_timer > 0.0:
				_screw_slide_timer = maxf(0.0, _screw_slide_timer - delta)
				if _screw_slide_timer <= 0.0:
					_enter_downed_state(_victim_ips_kd_forced or _down_otg_used, global_position)
				return

			# Ground Bounce (2-Stage: Phase A floor compression -> Phase B crisp rebound!) before collapsing into DOWNED
			if _pending_ground_bounce and not _ground_bounce_done and is_on_floor() and (was_airborne or pre_vy <= -1.2):
				_pending_ground_bounce = false
				_ground_bounce_done = true
				_bound_escape_window_timer = BOUND_ESCAPE_WINDOW_SEC
				_pending_knockdown = true
				_bound_compress_timer = BOUND_COMPRESS_HOLD_SEC
				_bound_rebound_pending = true
				_bound_rebound_vy = clampf(_ground_bounce_vel_y, 9.0, 11.8)
				velocity.y = 0.0
				knockback_vel *= 0.40
				_hitstun_timer = maxf(_hitstun_timer, 1.04)
				_airborne_chase_grace_timer = maxf(_airborne_chase_grace_timer, 0.35)
				hp = maxf(1.0, hp - 1.5)
				_trigger_ground_bounce_fx()
				_enter_hit_state(HitState.GROUND_BOUNCE, global_position, Vector3.UP, "ground_bounce", {"bounce_vy": _bound_rebound_vy})
				stats_changed.emit()
				return

			# 0-Frame-Delay Transition to DOWNED (DOWNED_OTG_PICKUP or HARD_KNOCKDOWN) upon floor landing!
			if _pending_knockdown and not _bound_rebound_pending and _air_takeoff_grace_frames <= 0 and is_on_floor() and velocity.y <= 0.5:
				_enter_downed_state(_victim_ips_kd_forced or _down_otg_used or _force_hard_kd_on_land or _down_hit_recovery, global_position)
				return

			if _hitstun_timer <= 0.0 and (is_on_floor() or not _pending_knockdown):
				var was_down_rec := _down_hit_recovery
				_pending_knockdown = false
				_pending_ground_bounce = false
				_ground_bounce_done = false
				if _is_guard_crushed:
					_is_guard_crushed = false
					guard_hp = maxf(guard_hp, 40.0)
					_update_guard_shield_visual()
				if _down_hit_recovery:
					_down_hit_recovery = false
					_down_otg_used = false
					wakeup_invincible_timer = maxf(wakeup_invincible_timer, maxf(WAKEUP_INVINCIBLE_DURATION, 0.75))
				if _victim_ips_kd_forced:
					_victim_ips_kd_forced = false
					wakeup_invincible_timer = maxf(wakeup_invincible_timer, 0.75)
				hit_reaction_kind = ""
				_clear_hit_state()
				state = State.IDLE
				if was_down_rec or (sd_rig != null and sd_rig.body_pivot != null and (absf(sd_rig.body_pivot.rotation.x) > 0.18 or absf(sd_rig.body_pivot.rotation.z) > 0.14)):
					_reset_rig_neutral_pose()

		State.DOWNED:
			_hitstun_timer -= delta
			if hit_state == HitState.DOWNED_OTG_PICKUP:
				_otg_window_timer = maxf(0.0, _otg_window_timer - delta)
				if _otg_window_timer <= 0.0:
					_down_otg_used = true
					_ukemi_timer = UKEMI_WINDOW
					_enter_hit_state(HitState.HARD_KNOCKDOWN, global_position, Vector3.UP, "hard_knockdown", {"is_otg_open": false, "otg_duration": 0.0})
			velocity.x = knockback_vel.x
			velocity.z = knockback_vel.z
			move_and_slide()
			if _hitstun_timer <= 0.0:
				_begin_wakeup()

		State.WAKEUP_ROLL:
			_wakeup_roll_timer -= delta
			var roll_ratio := clampf(_wakeup_roll_timer / WAKEUP_ROLL_DURATION, 0.0, 1.0)
			var roll_spd := WAKEUP_ROLL_SPEED * (0.75 + 0.50 * roll_ratio)
			velocity.x = _wakeup_roll_dir.x * roll_spd
			velocity.z = _wakeup_roll_dir.z * roll_spd
			move_and_slide()
			_dash_dust_timer -= delta
			if _dash_dust_timer <= 0.0:
				_dash_dust_timer = 0.06
				VfxHelper.spawn_foot_dust(vfx_parent, global_position + Vector3(0.0, 0.14, 0.0), Color(0.75, 0.90, 1.0))
			if _wakeup_roll_timer <= 0.0:
				velocity.x = 0.0
				velocity.z = 0.0
				if _is_guard_held() and guard_hp >= GUARD_REENTRY_MIN_HP and not _is_guard_crushed:
					state = State.GUARD
					_update_guard_shield_visual()
					guard_shield.visible = true
				else:
					state = State.IDLE
					_reset_rig_neutral_pose()

		State.THROW_WINDUP:
			_state_timer -= delta
			velocity.x = move_toward(velocity.x, 0.0, 55.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, 55.0 * delta)
			_throw_target = _aim_locked_target if ((_is_aiming() or _aim_was_active) and is_instance_valid(_aim_locked_target) and not _aim_locked_target.is_dead_or_respawning) else null
			if is_instance_valid(_throw_target):
				var to_t := _throw_target.global_position - global_position
				to_t.y = 0.0
				if to_t.length_squared() > 0.001:
					facing_dir = to_t.normalized()
			move_and_slide()
			if _state_timer <= 0.0:
				_release_held_item_throw()
				state = State.THROW_RECOVERY
				_state_timer = THROW_RECOVERY_TIME

		State.THROW_RECOVERY:
			_state_timer -= delta
			velocity.x = knockback_vel.x
			velocity.z = knockback_vel.z
			move_and_slide()
			if _state_timer <= 0.0:
				state = State.IDLE

		State.CHASE_DASH:
			_process_chase_dash(delta)

		State.ATTACK:
			_process_attack(delta)

func _trigger_ground_bounce_fx() -> void:
	# Reset state watchdog on genuine ground bounce so combo bounce NEVER falsely fires instant wakeup invulnerability!
	_state_stuck_timer = 0.0
	_apply_rig_hit_reaction("ground_bounce", Vector3.DOWN, 1.25)
	# #10 Phase 2: Exact victim floor-contact ground bounce crater, rings & cel stone chips (NEVER empty air!)
	if is_instance_valid(vfx_parent):
		var floor_impact_p := Vector3(global_position.x, global_position.y + 0.04, global_position.z)
		VfxHelper.spawn_ground_slam_impact(vfx_parent, floor_impact_p, HIT_STATE_COLOR_BOUNCE, 0.96)
	VfxHelper.spawn_damage_popup(vfx_parent, global_position, "BOUNCE!", Color(1.0, 0.82, 0.25))
	SfxHelper.play(vfx_parent, "ground_bounce", -5.0, randf_range(0.95, 1.06))
	apply_hitstop(0.048, 0.055, Vector3.UP)
	if camera_rig:
		camera_rig.add_shake(0.36)
		camera_rig.add_fov_punch(2.8)

func _open_wall_bounce_chase(victim: FighterBase) -> void:
	if is_dead_or_respawning or not is_instance_valid(victim) or victim.is_dead_or_respawning:
		return
	_chase_target = victim
	_chase_window_timer = maxf(_chase_window_timer, 0.85)
	_chase_kind = "c"
	_chase_step = 0

func _check_wall_bounce(pre_kb: Vector3) -> void:
	if _wall_bounce_cd > 0.0:
		return
	var flat_spd := Vector2(pre_kb.x, pre_kb.z).length()
	var is_3body_wall := (_last_attacker.body_morph_id != "") if is_instance_valid(_last_attacker) else (body_morph_id != "")
	var min_spd := (WALL_SPLAT_ELIGIBLE_MIN_SPEED if _can_wall_splat_this_hit else WALL_BOUNCE_MIN_SPEED) if is_3body_wall else WALL_BOUNCE_MIN_SPEED
	if flat_spd < min_spd:
		return
	if is_3body_wall and _victim_combo_ext_used:
		# Single-extension discipline (MAX_COMBO_EXTENSIONS = 1): if bound/screw/air-jump already used, NEVER wall-splat!
		return
	for i in get_slide_collision_count():
		var col := get_slide_collision(i)
		var n := col.get_normal()
		if absf(n.y) < 0.35:
			_wall_bounce_cd = 0.65
			_state_stuck_timer = 0.0
			var bounce_dir := Vector3(n.x, 0.0, n.z).normalized()
			hp = maxf(1.0, hp - 2.5)
			var hit_p := global_position + Vector3(0.0, 0.95, 0.0)
			_apply_rig_hit_reaction("wall_splat", -bounce_dir, clampf(flat_spd / 14.0, 0.85, 1.65))
			VfxHelper.spawn_hit_sparks(vfx_parent, hit_p, Color(1.0, 0.55, 0.15), 14, 3.0, 0.22, bounce_dir)
			VfxHelper.spawn_shockwave_ring(vfx_parent, hit_p, Color(1.0, 0.65, 0.2), 0.45, 4.4, 0.26, bounce_dir)
			VfxHelper.spawn_damage_popup(vfx_parent, global_position, "WALL SPLAT! -3" if is_3body_wall else "WALL BOUNCE! -3", Color(1.0, 0.6, 0.15))
			SfxHelper.play(vfx_parent, "wall_bounce", -4.0)
			if is_3body_wall:
				_consume_combo_extension("wall_splat")
				_can_wall_splat_this_hit = false
				_wall_splat_stick_timer = 0.16
				_wall_splat_entry_spd = flat_spd
				_wall_splat_peel_dir = bounce_dir
				knockback_vel = Vector3.ZERO
				velocity = Vector3.ZERO
				_hitstun_timer = maxf(_hitstun_timer, 1.22)
				_pending_knockdown = false
				apply_hitstop(HITSTOP_FINISHER * 0.70, 0.08, bounce_dir)
			else:
				var rebound_h := clampf(flat_spd * 0.68, 7.2, 12.5)
				knockback_vel = bounce_dir * rebound_h
				velocity.y = clampf(7.6 + flat_spd * 0.12, 7.6, 9.8)
				_hitstun_timer = maxf(_hitstun_timer, 0.92)
				_airborne_chase_grace_timer = maxf(_airborne_chase_grace_timer, 0.50)
				_pending_knockdown = true
				apply_hitstop(HITSTOP_FINISHER * 0.85, 0.09, bounce_dir)
			if camera_rig:
				camera_rig.add_shake(0.56)
				camera_rig.add_fov_punch(4.8)
			if is_instance_valid(_last_attacker) and not _last_attacker.is_dead_or_respawning:
				_last_attacker._open_wall_bounce_chase(self)
			stats_changed.emit()
			return

func _get_desired_move_vector() -> Vector3:
	return Vector3.ZERO

func _is_aiming() -> bool:
	return false

func _get_aim_input_vector() -> Vector3:
	return _get_desired_move_vector()

func _is_dash_held() -> bool:
	return false

func _is_guard_held() -> bool:
	return false

func is_dashing() -> bool:
	return state == State.DASH

## Rotates a horizontal unit direction toward target_dir without 180-degree lerp singularities.
static func _turn_dir_toward(cur_dir: Vector3, target_dir: Vector3, max_radians: float) -> Vector3:
	var t := Vector3(target_dir.x, 0.0, target_dir.z)
	if t.length_squared() <= 0.0001:
		return cur_dir
	t = t.normalized()
	var c := Vector3(cur_dir.x, 0.0, cur_dir.z)
	if c.length_squared() <= 0.0001:
		return t
	c = c.normalized()
	var angle := c.signed_angle_to(t, Vector3.UP)
	if absf(angle) <= max_radians:
		return t
	return c.rotated(Vector3.UP, signf(angle) * max_radians).normalized()

func _enter_dash_brake() -> void:
	state = State.BRAKE
	_state_timer = BRAKE_DURATION
	_dash_release_grace = 0.0
	_dash_turn_timer = 0.0
	VfxHelper.spawn_dust(vfx_parent, global_position, 3)

func _emit_dash_trail_fx(delta: float) -> void:
	_dash_dust_timer -= delta
	if _dash_dust_timer <= 0.0 and is_on_floor():
		_dash_dust_timer = 0.075
		VfxHelper.spawn_foot_dust(vfx_parent, global_position + Vector3(0.0, 0.14, 0.0), style_cfg.get("visor_color", Color(0.88, 0.92, 1.0)))
	_dash_afterimage_timer -= delta
	if _dash_afterimage_timer <= 0.0:
		_dash_afterimage_timer = 0.085
		var yaw := atan2(facing_dir.x, facing_dir.z)
		var g_col: Color = accessory_cfg.get("color", style_cfg["color"])
		var g_scl := visual_root.scale if visual_root else Vector3.ONE
		VfxHelper.spawn_dash_ghost(vfx_parent, global_position, yaw, g_col, g_scl, 0.20)

func _process_dash_state(delta: float) -> void:
	if _is_aiming() and is_on_floor():
		_enter_dash_brake()
		return

	if _dash_turn_timer > 0.0:
		_dash_turn_timer = maxf(0.0, _dash_turn_timer - delta)

	var move_vec := _get_desired_move_vector()
	var dash_speed: float = BASE_SPEED * get_speed_mult() * DASH_SPEED_MULT
	var move_vel := Vector3(velocity.x - knockback_vel.x, 0.0, velocity.z - knockback_vel.z)

	# Keep dashing through brief zero-input gaps (key swap / opposite overlap) before braking
	if move_vec.length_squared() <= 0.01:
		if _dash_release_grace > 0.0:
			_dash_release_grace = maxf(0.0, _dash_release_grace - delta)
		if _dash_release_grace <= 0.0:
			_enter_dash_brake()
			return
		move_vel = move_vel.move_toward(Vector3.ZERO, GROUND_STOP_DECEL * delta)
		velocity.x = move_vel.x + knockback_vel.x
		velocity.z = move_vel.z + knockback_vel.z
		move_and_slide()
		_emit_dash_trail_fx(delta)
		return

	if not _is_dash_held():
		_enter_dash_brake()
		return

	_dash_release_grace = DASH_RELEASE_GRACE

	var target_dir := move_vec.normalized()
	var align_dot := facing_dir.dot(target_dir)
	if align_dot < -0.5:
		# Sharp 180-degree reversal: instant facing snap + high-response turn impulse
		if _dash_turn_timer <= 0.0 and is_on_floor():
			VfxHelper.spawn_foot_dust(vfx_parent, global_position + Vector3(0.0, 0.14, 0.0), style_cfg.get("visor_color", Color(0.88, 0.92, 1.0)))
		facing_dir = target_dir
		_dash_turn_timer = DASH_TURN_LAG_TIME
	elif align_dot < 0.75:
		facing_dir = _turn_dir_toward(facing_dir, target_dir, PI * 18.0 * delta)
	else:
		facing_dir = _turn_dir_toward(facing_dir, target_dir, PI * 22.0 * delta)

	var target_vel := facing_dir * dash_speed
	if _dash_turn_timer > 0.0:
		move_vel = move_vel.move_toward(target_vel, GROUND_TURN_ACCEL * delta)
	elif align_dot < 0.75:
		move_vel = move_vel.move_toward(target_vel, GROUND_TURN_ACCEL * delta)
	else:
		move_vel = target_vel

	velocity.x = move_vel.x + knockback_vel.x
	velocity.z = move_vel.z + knockback_vel.z
	move_and_slide()
	_emit_dash_trail_fx(delta)

func start_dash() -> void:
	if active_emote_id != "" and not active_emote_is_victory:
		cancel_emote()
	if is_dead_or_respawning or (not is_on_floor() and _is_airborne_now()) or _is_aiming():
		return
	var is_dash_cancel := false
	if state == State.ATTACK:
		if not _can_dash_cancel_now():
			return
		is_dash_cancel = true
	elif not (state in [State.IDLE, State.MOVE, State.BRAKE]):
		return
	var mv := _get_desired_move_vector()
	if mv.length_squared() > 0.01:
		facing_dir = mv.normalized()
	if is_dash_cancel:
		combo_dash_cancels_used += 1
		var hit_just := _is_just_frame_window_open()
		_active_move = {}
		_special_mode = ""
		_buffered_input = ""
		_buffer_timer = 0.0
		_buffered_just_frame = false
		_combo_cancel_chain = true
		if hit_just:
			_trigger_just_frame_cancel(0.38)
		else:
			_just_frame_hit_elapsed = -1.0
		var cancel_spd := BASE_SPEED * get_speed_mult() * DASH_SPEED_MULT * 1.15
		velocity.x = facing_dir.x * cancel_spd
		velocity.z = facing_dir.z * cancel_spd
		VfxHelper.spawn_floating_text(vfx_parent, global_position + Vector3(0.0, 2.05, 0.0), "DASH CANCEL!", Color(1.0, 0.88, 0.28), 0.72)
		VfxHelper.spawn_dash_ghost(
			vfx_parent,
			global_position,
			atan2(facing_dir.x, facing_dir.z),
			Color(1.0, 0.86, 0.24),
			(visual_root.scale if visual_root else Vector3.ONE) * 1.04,
			0.26
		)
		SfxHelper.play(vfx_parent, "cancel_flash", -8.0, 1.24)
	state = State.DASH
	_dash_release_grace = DASH_RELEASE_GRACE
	_dash_turn_timer = 0.0
	_dash_dust_timer = 0.0
	_dash_afterimage_timer = 0.02
	VfxHelper.spawn_dust(vfx_parent, global_position, 4)
	VfxHelper.spawn_shockwave_ring(vfx_parent, global_position + Vector3(0.0, 0.15, 0.0), style_cfg["color"], 0.3, 2.2, 0.2)
	VfxHelper.spawn_dash_ghost(
		vfx_parent,
		global_position,
		atan2(facing_dir.x, facing_dir.z),
		accessory_cfg.get("color", style_cfg["color"]),
		visual_root.scale if visual_root else Vector3.ONE,
		0.22
	)
	SfxHelper.play(vfx_parent, "dash", -9.0, randf_range(0.95, 1.08))

func _has_ground_below(max_dist: float = 1.6) -> bool:
	var w3d := get_world_3d()
	if w3d == null:
		return false
	var space_state := w3d.direct_space_state
	if space_state == null:
		return false
	var from_p := global_position + Vector3(0.0, 0.25, 0.0)
	var to_p := global_position + Vector3(0.0, -max_dist, 0.0)
	var q := PhysicsRayQueryParameters3D.create(from_p, to_p)
	q.collision_mask = 1
	return not space_state.intersect_ray(q).is_empty()

func _release_grabbed_stun() -> void:
	if is_instance_valid(_grabbed_target) and not _grabbed_target.is_dead_or_respawning:
		if _grabbed_target.state == State.STUNNED:
			_grabbed_target._hitstun_timer = minf(_grabbed_target._hitstun_timer, 0.15)
	_grabbed_target = null

static func _is_passthrough_mode(mode_name: String) -> bool:
	return mode_name in [
		"dash_attack", "flame_rush", "cyber_phantom", "aim_chidori", "zoro_sanzen_sekai",
		"aim_rasengan", "aim_ice_time", "aim_light_sword", "aim_law_radio",
		"shanks_kamusari", "aim_yasuo_e", "aim_leesin_q2", "yasuo_last_breath",
		"naruto_twin_rasen", "kaido_ragnaraku", "kaido_flaming_dragon",
		"itachi_crow_dash", "pain_asura_rush", "zed_shadow_dash", "lux_prism_dash",
		"leesin_iron_rush", "luffy_jet_rifle", "sasuke_lightning_dash",
		"magma_hound_dash", "ice_capsule_dash", "light_kick_beam",
		"law_takt_surge", "shanks_charge", "yasuo_gale_dash", "zoro_asura_dash",
		"aim_hiraishin", "aim_law_shambles",
		"awk_cyber_overdrive_dash", "awk_cyber_dimension", "awk_yasuo_gale_twin",
		"awk_yasuo_hellfire_dash", "awk_yasuo_nightbringer_r", "awk_leesin_dragon_rush",
		"awk_zed_nebula_dash", "awk_zed_galaxy_mark", "awk_lux_prism_rush"
	] or mode_name.ends_with("_dash") or mode_name.ends_with("_rush")

func _apply_micro_soft_lock_on() -> void:
	if _is_aiming() or _aim_was_active or is_dead_or_respawning:
		return
	var is_post_passthrough := _passthrough_lock_timer > 0.0
	var max_dist := PASSTHROUGH_LOCK_RADIUS if is_post_passthrough else MICRO_LOCK_RADIUS
	var max_y := 2.2 if is_post_passthrough else 1.8
	var flat_face := Vector3(facing_dir.x, 0.0, facing_dir.z)
	flat_face = flat_face.normalized() if flat_face.length_squared() > 0.001 else Vector3.FORWARD
	var best_target: FighterBase = null
	var best_score := 9999.0
	for node in get_tree().get_nodes_in_group("fighters"):
		if node == self or not is_instance_valid(node) or is_allied_with(node):
			continue
		var other := node as FighterBase
		if other == null or other.is_dead_or_respawning or other.is_invincible():
			continue
		if absf(other.global_position.y - global_position.y) > max_y:
			continue
		var diff := other.global_position - global_position
		diff.y = 0.0
		var d := diff.length()
		if d < 0.02 or d > max_dist:
			continue
		var dir_n := diff / d
		var dot := flat_face.dot(dir_n)
		if not is_post_passthrough and dot < MICRO_LOCK_COS_LIMIT:
			continue
		var score := d - dot * 0.45
		if score < best_score:
			best_score = score
			best_target = other
	if is_instance_valid(best_target):
		var to_t := best_target.global_position - global_position
		to_t.y = 0.0
		if to_t.length_squared() > 0.001:
			facing_dir = to_t.normalized()
			_update_visual_facing()

func _is_roll_endpoint_safe(offset: Vector3) -> bool:
	var dest := global_position + offset
	var st_ext := ArenaBuilder.get_stage_half_extents(ArenaBuilder.current_stage)
	var half_x := maxf(4.5, st_ext.x - 1.1)
	var half_z := maxf(4.5, st_ext.y - 1.1)
	if absf(dest.x) > half_x or absf(dest.z) > half_z:
		return false
	if get_world_3d() == null:
		return true
	var ss := get_world_3d().direct_space_state
	if ss == null:
		return true
	var q := PhysicsRayQueryParameters3D.create(dest + Vector3(0.0, 1.4, 0.0), dest + Vector3(0.0, -2.6, 0.0))
	q.collision_mask = 1
	return not ss.intersect_ray(q).is_empty()

func _find_safe_roll_dir(preferred: Vector3) -> Vector3:
	var base_dir := Vector3(preferred.x, 0.0, preferred.z)
	if base_dir.length_squared() < 0.01:
		var threat := _last_attacker if (is_instance_valid(_last_attacker) and not _last_attacker.is_dead_or_respawning) else _find_nearest_enemy(12.0)
		if is_instance_valid(threat):
			base_dir = global_position - threat.global_position
			base_dir.y = 0.0
		if base_dir.length_squared() < 0.01:
			base_dir = -facing_dir
	base_dir = base_dir.normalized()
	var roll_dist := WAKEUP_ROLL_SPEED * WAKEUP_ROLL_DURATION
	var angles := [0.0, PI * 0.35, -PI * 0.35, PI * 0.65, -PI * 0.65, PI]
	for ang in angles:
		var cand := base_dir.rotated(Vector3.UP, ang).normalized()
		if _is_roll_endpoint_safe(cand * roll_dist):
			return cand
	var inward := Vector3(-global_position.x, 0.0, -global_position.z)
	return inward.normalized() if inward.length_squared() > 0.01 else base_dir

func try_aqua_rising_launch() -> bool:
	if is_dead_or_respawning or not is_on_floor():
		return false
	if state == State.ATTACK:
		if not _can_jump_cancel_now():
			return false
		_active_move = {}
		_special_mode = ""
		_buffered_input = ""
		_buffer_timer = 0.0
		state = State.IDLE
	if not (state in [State.IDLE, State.MOVE, State.AIMING, State.DASH, State.BRAKE, State.GUARD]):
		return false
	set_aim_visual(false)
	var b_id := body_morph_id if body_morph_id != "" else BODY_MORPH.BODY_AGILE
	var lmv := BODY_MORPH.get_aqua_v_launch_move(b_id)
	_special_mode = "aqua_v_launch"
	_active_move = lmv
	_combo_kind = "x"
	_combo_step = 0
	_combo_reset_timer = 0.92
	var lcol: Color = lmv.get("fx_color", Color(0.24, 0.94, 1.0)) as Color
	VfxHelper.spawn_floating_text(vfx_parent, global_position + Vector3(0.0, 2.35, 0.0), "아쿠아 공중 시동!!", lcol, 0.95)
	SfxHelper.play(vfx_parent, "jump", -6.0, 1.24)
	_begin_attack_state()
	return true

func _find_nearby_bounced_enemy(max_dist: float = 3.8) -> FighterBase:
	var best: FighterBase = null
	var best_d := max_dist
	var flat_face := Vector3(facing_dir.x, 0.0, facing_dir.z)
	flat_face = flat_face.normalized() if flat_face.length_squared() > 0.001 else Vector3.FORWARD
	for node in get_tree().get_nodes_in_group("fighters"):
		if node == self or not is_instance_valid(node) or is_allied_with(node):
			continue
		var tf := node as FighterBase
		if tf == null or tf.is_dead_or_respawning or tf.state != State.STUNNED:
			continue
		if tf.hit_state == HitState.GROUND_BOUNCE or (tf._victim_jw_bounce_count >= 1 and (not tf.is_on_floor() or tf.global_position.y > 0.12)):
			var d := global_position.distance_to(tf.global_position)
			if d <= best_d:
				var flat_to := Vector3(tf.global_position.x - global_position.x, 0.0, tf.global_position.z - global_position.z)
				var flat_d := flat_to.length()
				if flat_d >= 0.35 and flat_face.dot(flat_to / flat_d) < MICRO_LOCK_COS_LIMIT:
					continue
				best_d = d
				best = tf
	return best


func _can_bounce_followup_cancel_now() -> bool:
	return state == State.ATTACK and _attack_landed_this_move and _bounce_hit_landed_elapsed >= BOUNCE_FOLLOWUP_CANCEL_DELAY


func _find_nearby_airborne_stunned_enemy(max_dist: float = 6.6) -> FighterBase:
	var best: FighterBase = null
	var best_d := max_dist
	for node in get_tree().get_nodes_in_group("fighters"):
		if node == self or not is_instance_valid(node) or is_allied_with(node):
			continue
		var tf := node as FighterBase
		if tf == null or tf.is_dead_or_respawning or tf.state != State.STUNNED:
			continue
		if not tf.is_on_floor() or tf.velocity.y > 1.8 or tf.global_position.y > 0.30:
			var d := global_position.distance_to(tf.global_position)
			if d <= best_d:
				best_d = d
				best = tf
	return best

func _reset_victim_combo_state(keep_ips_flag: bool = false) -> void:
	_victim_combo_hits = 0
	_victim_stun_accum = 0.0
	if not keep_ips_flag:
		_victim_ips_kd_forced = false
	_victim_combo_ext_used = false
	_victim_combo_ext_kind = ""
	_victim_post_ext_hits = 0
	_victim_combo_damage_accum = 0.0
	_victim_combo_tier_cap = COMBO_MAX_DAMAGE_NO_MP
	_victim_combo_elapsed = 0.0
	_victim_juggle_active = false
	_victim_cast_mp_gain_accum = 0.0
	_victim_jw_bounce_count = 0
	_bound_compress_timer = 0.0
	_bound_rebound_pending = false
	_bounce_rebound_active = false
	_bound_escape_window_timer = 0.0
	_wall_splat_stick_timer = 0.0
	_wall_splat_entry_spd = 0.0
	_wall_splat_peel_dir = Vector3.ZERO
	_can_wall_splat_this_hit = false
	_pending_screw_slide = false
	_screw_slide_timer = 0.0
	_screw_slide_dir = Vector3.ZERO
	_hit_by_ultimate_lock = false


func _reset_air_combo_tracking() -> void:
	_air_weak_used = false
	_air_strong_used = false
	_air_special_used = false
	_air_c_chain_step = 0
	_air_c_total_since_takeoff = 0
	_air_x_bridge_landed = false
	_air_post_x_c_used = false
	_air_rejump_used = false
	_air_rejump_window_timer = 0.0
	_air_ext_phase = 0
	_jw_air_xc_landed = false


func _consume_combo_extension(ext_kind: String) -> void:
	_victim_combo_ext_used = true
	_victim_combo_ext_kind = ext_kind
	_victim_post_ext_hits = 0


func _get_juggle_gravity_mult() -> float:
	if state != State.STUNNED or (is_on_floor() and global_position.y <= 0.25 and velocity.y <= 0.1):
		return 1.0
	var otg_bonus := 0.35 if _down_otg_used else 0.0
	var h: int = _victim_combo_hits
	var p: int = _victim_post_ext_hits
	if _victim_combo_ext_used:
		if p <= 0:
			return minf(1.00 + otg_bonus, 2.50)
		elif p == 1:
			return minf(1.10 + otg_bonus, 2.50)
		elif p == 2:
			return minf(1.20 + otg_bonus, 2.50)
		else:
			return minf(1.95 + float(p - 3) * 0.25 + otg_bonus, 2.50)
	if h <= 3:
		return minf(1.00 + otg_bonus, 2.50)
	elif h == 4:
		return minf(1.12 + otg_bonus, 2.50)
	elif h == 5:
		return minf(1.26 + otg_bonus, 2.50)
	else:
		return minf(1.42 + float(h - 6) * 0.20 + otg_bonus, 2.50)


func _get_juggle_lift_mult() -> float:
	var h: int = _victim_combo_hits
	var p: int = _victim_post_ext_hits
	if _victim_combo_ext_used:
		if p <= 0:
			return 0.92
		elif p == 1:
			return 0.78
		elif p == 2:
			return 0.62
		else:
			return 0.45
	if h <= 3:
		return 1.00
	elif h == 4:
		return 0.90
	elif h == 5:
		return 0.80
	else:
		return 0.68


func _get_combo_pushback_params() -> Vector2:
	# Returns Vector2(mult, additive_bonus) for horizontal combo pushback scaling!
	var h: int = _victim_combo_hits
	var p: int = _victim_post_ext_hits
	if _victim_combo_ext_used:
		if p <= 0:
			return Vector2(1.00, 0.00)
		elif p == 1:
			return Vector2(1.15, 0.14)
		elif p == 2:
			return Vector2(1.38, 0.34)
		else:
			return Vector2(minf(1.65 + float(p - 3) * 0.28, 2.40), minf(0.65 + float(p - 3) * 0.35, 1.80))
	if h <= 3:
		return Vector2(1.00, 0.00)
	elif h == 4:
		return Vector2(1.12, 0.10)
	elif h == 5:
		return Vector2(1.26, 0.22)
	else:
		return Vector2(minf(1.45 + float(h - 6) * 0.22, 2.10), minf(0.42 + float(h - 6) * 0.28, 1.40))


func is_against_arena_wall(push_dir: Vector3 = Vector3.ZERO) -> bool:
	var st_ext := ArenaBuilder.get_stage_half_extents(ArenaBuilder.current_stage)
	var margin_x := maxf(3.5, st_ext.x - 1.35)
	var margin_z := maxf(3.5, st_ext.y - 1.35)
	if absf(global_position.x) >= margin_x:
		if push_dir.length_squared() < 0.01 or signf(push_dir.x) == signf(global_position.x):
			return true
	if absf(global_position.z) >= margin_z:
		if push_dir.length_squared() < 0.01 or signf(push_dir.z) == signf(global_position.z):
			return true
	for i in get_slide_collision_count():
		var c := get_slide_collision(i)
		if absf(c.get_normal().y) < 0.35:
			return true
	return false


func get_combo_escape_kind() -> String:
	if is_dead_or_respawning or state != State.STUNNED or freeze_timer > 0.0:
		return ""
	if _hit_by_ultimate_lock or _combo_escape_cd > 0.0:
		return ""
	if not _has_enough_mp(COMBO_ESCAPE_MP_COST):
		return ""
	if _bound_escape_window_timer > 0.0:
		return "bound_escape"
	if (not is_on_floor() or global_position.y > 0.25 or velocity.y > 1.5) and (_victim_combo_hits >= COMBO_ESCAPE_MIN_HITS or _victim_combo_ext_used):
		return "air_escape"
	return ""


func can_combo_escape_now() -> bool:
	return get_combo_escape_kind() != ""


func _is_escape_dest_safe(dest_xz: Vector3) -> bool:
	var st_ext := ArenaBuilder.get_stage_half_extents(ArenaBuilder.current_stage)
	var half_x := maxf(4.5, st_ext.x - 1.25)
	var half_z := maxf(4.5, st_ext.y - 1.25)
	if absf(dest_xz.x) > half_x or absf(dest_xz.z) > half_z:
		return false
	if get_world_3d() == null:
		return true
	var ss := get_world_3d().direct_space_state
	if ss == null:
		return true
	var top_y := maxf(global_position.y, 1.0) + 1.6
	var q := PhysicsRayQueryParameters3D.create(Vector3(dest_xz.x, top_y, dest_xz.z), Vector3(dest_xz.x, -3.5, dest_xz.z))
	q.collision_mask = 1
	return not ss.intersect_ray(q).is_empty()


func _find_safe_escape_dir(travel_dist: float) -> Vector3:
	var base_dir := _get_desired_move_vector()
	base_dir.y = 0.0
	if base_dir.length_squared() < 0.01:
		var threat := _last_attacker if (is_instance_valid(_last_attacker) and not _last_attacker.is_dead_or_respawning) else _find_nearest_enemy(12.0)
		if is_instance_valid(threat):
			base_dir = global_position - threat.global_position
			base_dir.y = 0.0
		if base_dir.length_squared() < 0.01:
			base_dir = -facing_dir
	base_dir = base_dir.normalized()
	var check_d := maxf(2.2, travel_dist)
	var angles := [0.0, PI * 0.35, -PI * 0.35, PI * 0.65, -PI * 0.65, PI]
	for ang in angles:
		var cand := base_dir.rotated(Vector3.UP, ang).normalized()
		if _is_escape_dest_safe(global_position + cand * check_d):
			return cand
	var inward := Vector3(-global_position.x, 0.0, -global_position.z)
	return inward.normalized() if inward.length_squared() > 0.01 else base_dir


func try_combo_escape() -> bool:
	var esc_kind := get_combo_escape_kind()
	if esc_kind == "":
		return false
	# Minefield 3: Immediately pierce & clear any active hitstop!
	_hitstop_timer = 0.0
	_hitstop_shake_amp = 0.0
	if visual_root:
		visual_root.position = Vector3.ZERO
	if not training_infinite_mp:
		mp = maxf(0.0, mp - COMBO_ESCAPE_MP_COST)
	_combo_escape_cd = COMBO_ESCAPE_COOLDOWN
	combo_escapes_used += 1
	var threat := _last_attacker if (is_instance_valid(_last_attacker) and not _last_attacker.is_dead_or_respawning) else _find_nearest_enemy(12.0)
	var away_dir := _find_safe_escape_dir(2.5 if esc_kind == "air_escape" else 1.4)
	if is_instance_valid(threat):
		var to_th := threat.global_position - global_position
		to_th.y = 0.0
		if to_th.length_squared() > 0.01:
			facing_dir = to_th.normalized()
	else:
		facing_dir = -away_dir
	_hitstun_timer = 0.0
	_ukemi_timer = 0.0
	_pending_knockdown = false
	_pending_ground_bounce = false
	_ground_bounce_done = false
	_clear_hit_state()
	_is_guard_crushed = false
	_down_otg_used = false
	_down_hit_recovery = false
	_reset_victim_combo_state()
	_active_move = {}
	_special_mode = ""
	var esc_col := Color(0.32, 0.96, 1.0)
	if esc_kind == "air_escape":
		state = State.MOVE
		_reset_air_combo_tracking()
		knockback_vel = away_dir * COMBO_ESCAPE_AIR_BACK_VX
		velocity.x = knockback_vel.x
		velocity.z = knockback_vel.z
		velocity.y = COMBO_ESCAPE_AIR_VY
		invincible_timer = maxf(invincible_timer, COMBO_ESCAPE_AIR_IFRAMES)
		_escape_pose_timer = 0.36
		_apply_rig_hit_reaction("escape_backflip", away_dir, 1.15)
		VfxHelper.spawn_slash_arc(vfx_parent, global_position + Vector3(0.0, 0.95, 0.0), away_dir, esc_col)
		VfxHelper.spawn_floating_text(vfx_parent, global_position + Vector3(0.0, 2.25, 0.0), "공중 탈출! -28 MP", esc_col, 0.98)
	else:
		if not is_on_floor():
			move_and_collide(Vector3(0.0, -1.55, 0.0))
		state = State.IDLE
		knockback_vel = away_dir * COMBO_ESCAPE_BOUND_PUSH_VX
		velocity = Vector3(knockback_vel.x, 0.0, knockback_vel.z)
		invincible_timer = maxf(invincible_timer, COMBO_ESCAPE_BOUND_IFRAMES)
		_escape_pose_timer = 0.24
		_apply_rig_hit_reaction("escape_tech_stand", away_dir, 1.05)
		VfxHelper.spawn_slash_arc(vfx_parent, global_position + Vector3(0.0, 0.75, 0.0), away_dir, esc_col)
		VfxHelper.spawn_floating_text(vfx_parent, global_position + Vector3(0.0, 2.15, 0.0), "즉시 기상! -28 MP", esc_col, 0.98)
	_set_invincible_visual(true)
	_update_visual_facing()
	SfxHelper.play(self, "vv_escape", -4.0)
	stats_changed.emit()
	return true


func _handle_stunned_jump_input() -> void:
	if _vv_tap_armed and _vv_tap_timer > 0.0:
		_vv_tap_armed = false
		_vv_tap_timer = 0.0
		try_combo_escape()
	else:
		_vv_tap_armed = true
		_vv_tap_timer = VV_ESCAPE_TAP_WINDOW


func try_air_jump_cancel_ext() -> bool:
	if is_dead_or_respawning or body_morph_id != BODY_MORPH.BODY_AGILE:
		return false
	if not _is_airborne_now() or _air_rejump_used:
		return false
	if _air_rejump_window_timer <= 0.0 or _last_hit_was_guarded:
		return false
	var is_jw := JUNGWON_PROFILE.is_jungwon(self)
	if is_jw:
		# Jungwon MP Profile: 2nd air jump cancel is STRICTLY gated behind landing Air XC MP uppercut!
		if not _jw_air_xc_landed:
			return false
	else:
		if _air_c_chain_step < 1 and not _air_x_bridge_landed and not _air_post_x_c_used:
			return false
	var target := _last_attack_target
	if not is_instance_valid(target) or target.is_dead_or_respawning or target.state != State.STUNNED:
		return false
	if target.is_on_floor() and target.global_position.y <= 0.25:
		return false
	if target._victim_combo_ext_used:
		return false

	_air_rejump_used = true
	_air_rejump_window_timer = 0.0
	_air_ext_phase = 1
	_air_weak_used = false
	_air_strong_used = false
	_air_special_used = false
	target._consume_combo_extension("air_jump_cancel")
	target._hitstun_timer = maxf(target._hitstun_timer, 0.80)

	_active_move = {}
	_special_mode = ""
	_buffered_input = ""
	_buffered_special_slot = ""
	_buffer_timer = 0.0
	_buffered_just_frame = false
	_queued_extra_c = false
	_queued_x_after_c = false
	state = State.MOVE

	var to_f := target.global_position - global_position
	to_f.y = 0.0
	var fd := to_f.length()
	if fd > 0.05:
		facing_dir = to_f / fd
		_update_visual_facing()
		var chase_vx := clampf((fd - 0.82) * 5.0, 0.0, 10.5)
		velocity.x = facing_dir.x * chase_vx
		velocity.z = facing_dir.z * chase_vx
	# Minefield 5: Tightly clamped 2nd air jump vy [7.8, 9.6] so total air frames stay <= 96f (< 105f)!
	velocity.y = clampf(maxf(8.6, target.velocity.y + 3.2), 7.8, 9.6)
	target.velocity.y = maxf(target.velocity.y, 3.8)
	var ext_col := Color(0.32, 0.96, 1.0)
	VfxHelper.spawn_slash_arc(vfx_parent, global_position + Vector3(0.0, 0.35, 0.0), Vector3.UP, ext_col)
	VfxHelper.spawn_floating_text(vfx_parent, global_position + Vector3(0.0, 2.35, 0.0), "2단 도약! [연장 1/1]", ext_col, 0.90)
	SfxHelper.play(vfx_parent, "jump", -6.0, 1.36)
	return true


func try_jump() -> void:
	if active_emote_id != "" and not active_emote_is_victory:
		cancel_emote()
	# Minefield 1: STUNNED jump input routes EXCLUSIVELY to VV 2-tap escape (NEVER free DOWNED Ukemi!)
	if state == State.STUNNED:
		if freeze_timer > 0.0:
			_accelerate_freeze_thaw(FREEZE_MASH_REDUCTION)
			return
		_handle_stunned_jump_input()
		return
	if global_position.y < -1.5 and not _has_ground_below(2.0):
		return
	# Ukemi (낙법): FREE tech-roll escape ONLY from State.DOWNED (~3.2m directional/away, >=0.65s i-frames, +5 MP)!
	if state == State.DOWNED and _ukemi_timer > 0.0 and _has_ground_below(0.85):
		var roll_dir := _find_safe_roll_dir(_get_desired_move_vector())
		state = State.WAKEUP_ROLL
		hit_reaction_kind = ""  # else the rig keeps replaying the knockdown clip over the whole roll
		_wakeup_roll_dir = roll_dir
		_wakeup_roll_timer = WAKEUP_ROLL_DURATION
		_dash_dust_timer = 0.0
		facing_dir = roll_dir
		_pending_knockdown = false
		_pending_ground_bounce = false
		_ground_bounce_done = false
		_clear_hit_state()
		_is_guard_crushed = false
		_down_otg_used = false
		_down_hit_recovery = false
		_reset_victim_combo_state()
		_ukemi_timer = 0.0
		_hitstun_timer = 0.0
		invincible_timer = maxf(invincible_timer, UKEMI_INVINCIBLE_DURATION)
		mp = minf(max_mp, mp + UKEMI_MP_BONUS)
		velocity.y = 0.0
		knockback_vel = Vector3.ZERO
		_set_invincible_visual(true)
		_update_visual_facing()
		stats_changed.emit()
		VfxHelper.spawn_shockwave_ring(vfx_parent, global_position + Vector3(0.0, 0.2, 0.0), Color(0.35, 0.95, 1.0), 0.35, 3.2, 0.22)
		VfxHelper.spawn_damage_popup(vfx_parent, global_position, "UKEMI! +5 MP", Color(0.35, 0.95, 1.0))
		SfxHelper.play(vfx_parent, "ukemi", -6.0)
		return

	# Agile Airborne 1-Time Combo Extension Re-Jump ([V] mid-air after unguarded hit!)
	if _is_airborne_now():
		if try_air_jump_cancel_ext():
			return
		return

	if state == State.CHARGING and _charge_elapsed < CHARGE_BREAK_TIME * 0.60:
		state = State.IDLE
		_charge_elapsed = 0.0
		_charge_ready_pinged = false
		_charge_telegraph_spawned = false

	if state == State.ATTACK and is_on_floor():
		if _can_jump_cancel_now():
			var hit_just := _is_just_frame_window_open()
			_active_move = {}
			_special_mode = ""
			_buffered_input = ""
			_buffer_timer = 0.0
			_buffered_just_frame = false
			_combo_cancel_chain = true
			if hit_just:
				_trigger_just_frame_cancel(0.45)
			else:
				_just_frame_hit_elapsed = -1.0
			if not (body_morph_id != "" and is_instance_valid(_find_nearby_airborne_stunned_enemy(6.6))):
				VfxHelper.spawn_floating_text(vfx_parent, global_position + Vector3(0.0, 2.0, 0.0), "JUMP CANCEL!", Color(0.55, 0.94, 1.0), 0.65)
			state = State.IDLE
		else:
			_buffered_input = "jump"
			_buffer_timer = INPUT_BUFFER_GENEROUS
			_buffered_just_frame = _is_just_frame_window_open()
			return

	if state in [State.IDLE, State.MOVE, State.AIMING, State.DASH, State.BRAKE, State.GUARD] and is_on_floor():
		set_aim_visual(false)
		_reset_air_combo_tracking()
		# Phase 5 3-Body Purity: [V] Air-Chase (CHASE_DASH) is EXCLUSIVELY Agile (BODY_AGILE)! Balanced & Heavy perform normal jumps ONLY.
		var air_foe: FighterBase = null
		if body_morph_id == BODY_MORPH.BODY_AGILE:
			air_foe = _find_nearby_airborne_stunned_enemy(6.6)
		_air_dash_momentum = 1.32 if state == State.DASH else 1.0
		var jv := BASE_JUMP * get_jump_mult()
		if is_instance_valid(air_foe):
			# Crisp direct snap-chase to opponent's front nose (<=0.90m, clamped y<=2.05m, <=0.24s) — zero ceiling overshoot!
			var to_f := air_foe.global_position - global_position
			to_f.y = 0.0
			if to_f.length_squared() > 0.002:
				facing_dir = to_f.normalized()
				_update_visual_facing()
			state = State.CHASE_DASH
			_is_manual_v_air_chase = true
			_recent_jump_timer = 0.15
			_chase_target = air_foe
			_chase_elapsed = 0.0
			_chase_afterimage_timer = 0.0
			_chase_window_timer = 0.0
			var jet_col := HIT_STATE_COLOR_AIRBORNE
			if is_instance_valid(vfx_parent):
				VfxHelper.spawn_rising_launch_vortex(vfx_parent, global_position, jet_col, 0.92)
				VfxHelper.spawn_shockwave_ring(vfx_parent, global_position + Vector3(0.0, 0.22, 0.0), jet_col.lightened(0.24), 0.35, 2.25, 0.20)
				VfxHelper.spawn_floating_text(vfx_parent, global_position + Vector3(0.0, 2.25, 0.0), "[V] 공중 추격!!", jet_col, 0.90)
				SfxHelper.play(vfx_parent, "jump", -6.0, 1.28)
			if camera_rig:
				camera_rig.add_fov_punch(2.4)
		else:
			state = State.MOVE
			velocity.y = jv
			_recent_jump_timer = 0.15
			var jcol: Color = accessory_cfg.get("color", Color(0.65, 0.90, 1.0)) as Color
			VfxHelper.spawn_shockwave_ring(vfx_parent, global_position + Vector3(0.0, 0.14, 0.0), jcol.lightened(0.30), 0.28, 1.95, 0.22)
			SfxHelper.play(vfx_parent, "jump", -9.0, randf_range(0.98, 1.08))
		VfxHelper.spawn_dust(vfx_parent, global_position, 5)

func try_guard(pressed: bool) -> void:
	if pressed and active_emote_id != "" and not active_emote_is_victory:
		cancel_emote()
	if state == State.STUNNED and freeze_timer > 0.0:
		if pressed:
			_accelerate_freeze_thaw(FREEZE_MASH_REDUCTION)
		return
	var can_cancel_roll := (state == State.WAKEUP_ROLL and _wakeup_roll_timer <= 0.14)
	if pressed and is_on_floor() and (state in [State.IDLE, State.MOVE, State.DASH, State.BRAKE] or can_cancel_roll) and guard_hp >= GUARD_REENTRY_MIN_HP and not _is_guard_crushed:
		if can_cancel_roll:
			_wakeup_roll_timer = 0.0
			velocity.x = 0.0
			velocity.z = 0.0
		state = State.GUARD
		_update_guard_shield_visual()
		guard_shield.visible = true
	elif not pressed and state == State.GUARD:
		state = State.IDLE
		guard_shield.visible = false

func try_guard_counter() -> bool:
	if is_dead_or_respawning or _guard_counter_timer <= 0.0:
		return false
	if not (state in [State.GUARD, State.IDLE, State.MOVE]):
		return false
	var gc_cost := _get_guard_counter_cost()
	if not _has_enough_mp(gc_cost):
		_notify_insufficient_mp(gc_cost)
		return false
	_start_guard_counter()
	return true

func try_grab() -> bool:
	# 3-Body mode: Generic F-key grab is completely disabled for ALL 3 bodies!
	# Only Heavy's XC command grab (jw_heavy_cmd_grab) exists in 3-Body mode.
	if body_morph_id != "":
		return false
	if active_emote_id != "" and not active_emote_is_victory:
		cancel_emote()
	if is_dead_or_respawning or not is_on_floor() or _grab_cooldown > 0.0:
		return false
	if not (state in [State.IDLE, State.MOVE, State.DASH, State.BRAKE, State.GUARD]):
		return false
	var target := _find_nearest_enemy(GRAB_RADIUS)
	if target == null or target.is_invincible() or target.state in [State.DOWNED, State.DEAD]:
		_grab_cooldown = 0.14
		return false
	if absf(target.global_position.y - global_position.y) > 1.75:
		_grab_cooldown = 0.14
		return false

	var to_t := target.global_position - global_position
	to_t.y = 0.0
	if to_t.length_squared() > 0.001:
		facing_dir = to_t.normalized()
	_grabbed_target = target
	state = State.GRAB_HOLD
	_state_timer = GRAB_HOLD_TIME
	guard_shield.visible = false
	target.state = State.STUNNED
	target._hitstun_timer = 0.78
	target._active_move = {}
	target._special_mode = ""
	target.guard_shield.visible = false
	VfxHelper.spawn_burst(vfx_parent, target.global_position + Vector3(0.0, 1.0, 0.0), Color(1.0, 0.78, 0.25), 0.3, 2.2, 0.18)
	VfxHelper.spawn_damage_popup(vfx_parent, target.global_position, "GRAB!", Color(1.0, 0.85, 0.25))
	SfxHelper.play(vfx_parent, "grab", -6.0)
	return true

func _release_grab_throw() -> void:
	var target := _grabbed_target
	_grabbed_target = null
	state = State.THROW_RECOVERY
	_state_timer = 0.18
	if is_instance_valid(target) and not target.is_dead_or_respawning:
		target.global_position = global_position + facing_dir * 0.95 + Vector3(0.0, 0.65, 0.0)
		target.receive_hit(self, 5.5, facing_dir, 17.5, 6.8, 0.82, Color(1.0, 0.65, 0.15), true, true)
		target._apply_rig_hit_reaction("knockback", facing_dir, 1.25)
		VfxHelper.spawn_damage_popup(vfx_parent, target.global_position, "THROW!", Color(1.0, 0.75, 0.2))
		on_attack_landed(true, target, false)
		if camera_rig:
			camera_rig.add_fov_punch(4.5)

func can_start_charge_strong() -> bool:
	if _combo_reset_timer > 0.0 and _combo_step >= 1 and _jw_cmd_grab_bounced_timer <= 0.0:
		return false
	return not is_dead_or_respawning and (is_on_floor() or not _is_airborne_now()) and held_item_type == -1 and (state in [State.IDLE, State.MOVE])

func start_charge_strong() -> void:
	if active_emote_id != "" and not active_emote_is_victory:
		cancel_emote()
	state = State.CHARGING
	_charge_elapsed = 0.0
	_charge_ready_pinged = false
	_charge_telegraph_spawned = false

func release_charge_strong() -> void:
	if state != State.CHARGING:
		return
	var req_chg := CHARGE_BREAK_TIME * 0.72 if _jw_cmd_grab_bounced_timer > 0.0 else CHARGE_BREAK_TIME
	var charged := _charge_elapsed >= req_chg
	state = State.IDLE
	_charge_telegraph_spawned = false
	if not charged:
		try_strong_attack()
		return
	# Wave 21 + Jungwon Profile: Per-body × Per-weapon signature D꾹
	if body_morph_id != "":
		var cmv: Dictionary
		if JUNGWON_PROFILE.is_jungwon(self):
			var after_grab_bnc := (_jw_cmd_grab_bounced_timer > 0.0)
			_jw_cmd_grab_bounced_timer = 0.0
			cmv = JUNGWON_PROFILE.get_jungwon_charge_move(body_morph_id, body_weapon_id, after_grab_bnc)
		else:
			cmv = BODY_MORPH.get_charge_move(body_morph_id, body_weapon_id)
		_special_mode = str(cmv.get("id", "morph_bal_charge_bounce"))
		_active_move = cmv
		var c_col: Color = cmv.get("fx_color", Color(1.0, 0.65, 0.14)) as Color
		var c_lbl: String = str(cmv.get("label", "체형 D꾹!!"))
		if c_lbl.contains("] "):
			c_lbl = c_lbl.split("] ", false, 1)[1]
		VfxHelper.spawn_floating_text(vfx_parent, global_position + Vector3(0.0, 2.75, 0.0), c_lbl, c_col, 1.08 if body_morph_id == BODY_MORPH.BODY_HEAVY else 0.98)
		SfxHelper.play(vfx_parent, "special", -5.0, 0.84 if body_morph_id == BODY_MORPH.BODY_HEAVY else 1.16)
		_begin_attack_state()
		return
	_special_mode = "charge_break"
	var x_list: Array = style_cfg.get("x_combo", [])
	var base_x: Dictionary = x_list[0] if not x_list.is_empty() else {"damage": 5.0, "kb_horiz": 2.0, "kb_vert": 7.5, "radius": 2.35}
	_active_move = {
		"id": "charge_break",
		"label": "가드 브레이크 (무릎 꿇기)!",
		"damage": snappedf(clampf(float(base_x.get("damage", 5.0)) * 1.24, 5.2, 6.4), 0.1),
		"windup": 0.08,
		"active": 0.22,
		"recovery": 0.30,
		"kb_horiz": 0.50,
		"kb_vert": 0.0,
		"hitstun": 0.84,
		"radius": minf(float(base_x.get("radius", 2.1)), 2.2),
		"melee_reach": 2.10,
		"melee_width": 0.78,
		"melee_arc_dot": 0.16,
		"is_strong_mp": true,
		"gains_mp": true,
		"opens_chase": false,
		"spawns_projectile": false,
		"breaks_guard": true,
		"causes_knockdown": false,
		"kneel_stagger": true,
		"fighter_hit_reaction": "kneel",
		"fx_color": Color(1.0, 0.78, 0.12),
	}
	var gc_rad: float = float(_active_move.get("radius", 2.94))
	var gc_col: Color = _active_move.get("fx_color", Color(1.0, 0.78, 0.12))
	VfxHelper.spawn_shockwave_ring_exact(vfx_parent, global_position + Vector3(0.0, 0.16, 0.0), gc_col, gc_rad, 0.26)
	VfxHelper.spawn_haki_lightning(vfx_parent, global_position + Vector3(0.0, 0.95, 0.0), gc_rad, 7, 0.36)
	VfxHelper.spawn_elemental_hit_burst(vfx_parent, global_position + Vector3(0.0, 0.95, 0.0), facing_dir, _resolve_move_vfx_element(_active_move, "guard_counter"), gc_col, true, true)
	SfxHelper.play(vfx_parent, "special", -6.0, 1.15)
	_begin_attack_state()

func _is_airborne_now() -> bool:
	if state == State.ATTACK and _started_attack_on_floor and float(_active_move.get("self_lift_vy", 0.0)) <= 0.1 and global_position.y < 0.72:
		return false
	if velocity.y > 3.5:
		return true
	if is_on_floor():
		return false
	return not _has_ground_below(0.32)

func _can_do_air_weak() -> bool:
	if _air_c_total_since_takeoff >= AIR_C_ABSOLUTE_HARD_CAP:
		return false
	if body_morph_id == BODY_MORPH.BODY_AGILE:
		if _air_ext_phase == 1 or _air_ext_phase == 2:
			return true
		if _air_ext_phase >= 3 or _air_special_used:
			return false
		if JUNGWON_PROFILE.is_jungwon(self):
			if not _air_weak_used and not _air_strong_used:
				return true
			return _air_c_chain_step == 1 and not _air_strong_used
		if not _air_weak_used and not _air_strong_used:
			return true
		if _air_c_chain_step == 1 and not _air_strong_used:
			return true
		if _air_x_bridge_landed and not _air_post_x_c_used:
			return true
		return false
	return not _air_weak_used and not _air_strong_used and not _air_special_used

func _can_do_air_strong() -> bool:
	if _air_strong_used or _air_special_used:
		return false
	if body_morph_id == BODY_MORPH.BODY_AGILE:
		if _air_ext_phase >= 1:
			return JUNGWON_PROFILE.is_jungwon(self) and _air_ext_phase <= 2
		return true
	return not _air_weak_used

func try_weak_attack() -> void:
	if active_emote_id != "" and not active_emote_is_victory:
		cancel_emote()
	if is_dead_or_respawning:
		return
	if state == State.STUNNED and freeze_timer > 0.0:
		_accelerate_freeze_thaw(FREEZE_MASH_REDUCTION)
		return
	if _is_airborne_now() and not _can_do_air_weak():
		return
	if state == State.WAKEUP_ROLL and _wakeup_roll_timer <= 0.12:
		_wakeup_roll_timer = 0.0
		velocity.x = 0.0
		velocity.z = 0.0
		state = State.IDLE
	if state == State.CHARGING and _charge_elapsed < CHARGE_BREAK_TIME * 0.55:
		state = State.IDLE
		_charge_elapsed = 0.0
		_charge_ready_pinged = false
	if state == State.CHASE_DASH and _is_manual_v_air_chase:
		_buffered_input = "c"
		_buffer_timer = INPUT_BUFFER_GENEROUS
		return
	if state == State.ATTACK:
		var allow_bounce_cancel := (_bounce_hit_landed_elapsed >= 0.0)
		if (bool(_active_move.get("chain_finisher", false)) or _is_chain_finisher_attack) and not allow_bounce_cancel:
			_queued_extra_c = false
			return
		if _can_chain_cancel_now("c") or _can_bounce_followup_cancel_now():
			var hit_just := _is_just_frame_window_open()
			var was_bounce_cancel := _can_bounce_followup_cancel_now()
			_buffered_input = ""
			_buffer_timer = 0.0
			_buffered_just_frame = false
			_queued_extra_c = false
			_bounce_hit_landed_elapsed = -1.0
			_active_move = {}
			_special_mode = ""
			if was_bounce_cancel:
				_combo_kind = ""
				_combo_step = 0
				_combo_reset_timer = 0.0
			if hit_just:
				_trigger_just_frame_cancel()
			state = State.IDLE
		else:
			if _buffered_input == "c" and body_morph_id != "" and _combo_kind == "c" and _combo_step == 1 and _get_c_combo_chain().size() >= 3:
				_queued_extra_c = true
			_queued_x_after_c = false  # a later C overrides a pending X (last input wins, like the 1-slot buffer)
			_buffered_input = "c"
			_buffer_timer = maxf(INPUT_BUFFER_GENEROUS, 0.48)
			_buffered_just_frame = _is_just_frame_window_open()
			return
	if not (state in [State.IDLE, State.MOVE, State.DASH, State.BRAKE, State.GUARD]):
		return

	# 0) Guard Counter if blocked an attack within GUARD_COUNTER_WINDOW!
	# Works both while holding guard (V) OR right after releasing X+C guard!
	if _guard_counter_timer > 0.0 and _has_enough_mp(_get_guard_counter_cost()) and state in [State.GUARD, State.IDLE, State.MOVE]:
		_start_guard_counter()
		return

	# 1) Legacy chase follow-up (disabled in 3-Body mode so manual [V] handles Aqua air-chase, never auto-teleport on C!)
	if body_morph_id == "" and _chase_window_timer > 0.0 and is_instance_valid(_chase_target) and not _chase_target.is_dead_or_respawning:
		var mid_ground_c_chain := is_on_floor() and _combo_kind == "c" and _combo_reset_timer > 0.0 and _combo_step > 0
		if not mid_ground_c_chain or (not _chase_target.is_on_floor() and _chase_target.position.y > 0.45):
			_execute_chase_followup()
			return

	# 2) Held Bomb throws on C or X
	if held_item_type == FieldItem.ItemType.BOMB:
		_start_throw_windup()
		return

	# 3) Held Power Bat swings on C (manual facing_dir — zero auto-aim!)
	if held_item_type == FieldItem.ItemType.POWER_BAT:
		_start_bat_swing()
		return

	# 4) Pickup nearby field item ONLY in neutral standing state with no enemy in brawl range!
	if held_item_type == -1 and is_on_floor() and state in [State.IDLE, State.MOVE] and (_combo_reset_timer <= 0.0 or _combo_step == 0):
		var nearby_foe := _find_nearest_enemy(2.6)
		if nearby_foe == null:
			var item := _find_nearest_field_item(ITEM_PICKUP_RADIUS)
			if item != null:
				_pickup_item(item)
				return

	# 5) Dash Weak Attack (D+C) — only while actively dashing or within initial 0.06s brake!
	if not _is_airborne_now() and style_cfg.has("d_c") and (state == State.DASH or (state == State.BRAKE and (BRAKE_DURATION - _state_timer) <= 0.06)):
		if body_morph_id != "":
			_combo_kind = ""
			_combo_step = 0
			_combo_reset_timer = 0.0
			_jw_after_dc_pickup = (body_morph_id == BODY_MORPH.BODY_BALANCED)
			_jw_after_dc_timer = 0.68 if _jw_after_dc_pickup else 0.0
		else:
			_combo_kind = "c"
			_combo_step = 1
			_combo_reset_timer = 0.88
			_jw_after_dc_pickup = false
			_jw_after_dc_timer = 0.0
		_start_move(_get_accessory_basic_move(style_cfg["d_c"], "d_c", 0), "dash_c")
		return

	# 6) Air C combo (Agile finite hit-gated air chain + strict 1-cast whiff cap!)
	if _is_airborne_now():
		if not _can_do_air_weak():
			return
		_air_c_total_since_takeoff += 1
		if body_morph_id == BODY_MORPH.BODY_AGILE:
			var is_jw := JUNGWON_PROFILE.is_jungwon(self)
			if _air_ext_phase == 1:
				_air_ext_phase = 2
				_start_move(JUNGWON_PROFILE.get_jungwon_air_chain_move("air_c_ext1", body_weapon_id) if is_jw else BODY_MORPH.get_agile_air_chain_move("air_c_ext1", body_weapon_id), "agile_air_chain")
			elif _air_ext_phase == 2:
				_air_ext_phase = 3
				_air_weak_used = true
				_air_strong_used = true
				_start_move(JUNGWON_PROFILE.get_jungwon_air_chain_move("air_c_ext2", body_weapon_id) if is_jw else BODY_MORPH.get_agile_air_chain_move("air_c_ext2", body_weapon_id), "agile_air_chain")
			elif not is_jw and _air_x_bridge_landed and not _air_post_x_c_used:
				_air_post_x_c_used = true
				_start_move(BODY_MORPH.get_agile_air_chain_move("air_c3", body_weapon_id), "agile_air_chain")
			elif _air_c_chain_step == 1:
				_air_c_chain_step = -1
				_start_move(JUNGWON_PROFILE.get_jungwon_air_chain_move("air_c2", body_weapon_id) if is_jw else BODY_MORPH.get_agile_air_chain_move("air_c2", body_weapon_id), "agile_air_chain")
			else:
				_air_weak_used = true
				_start_move(_get_accessory_basic_move(style_cfg["air_c"], "air_c", 0), "agile_air_chain")
			return
		if style_cfg.has("air_c"):
			_air_weak_used = true
			_start_move(_get_accessory_basic_move(style_cfg["air_c"], "air_c", 0), "air_c")
		return

	_jw_after_dc_pickup = false
	_jw_after_dc_timer = 0.0

	var c_chain: Array = _get_c_combo_chain()
	if c_chain.is_empty():
		return
	if _combo_kind != "c" or _combo_reset_timer <= 0.0:
		_combo_step = 0
	var step_idx := clampi(_combo_step, 0, c_chain.size() - 1)
	var move: Dictionary = (c_chain[step_idx] as Dictionary).duplicate()
	var is_last_c := (step_idx >= c_chain.size() - 1)
	if is_last_c:
		move["chain_finisher"] = true
		_queued_extra_c = false
		_combo_kind = ""
		_combo_step = 0
		_combo_reset_timer = 0.0
	else:
		_combo_kind = "c"
		_combo_step = step_idx + 1
		_combo_reset_timer = 1.08 if body_morph_id != "" else 0.96
		_last_c_step_elapsed = 0.0
		_c_neutral_elapsed = 0.0
	_start_move(move, "ground_c")

func _can_trigger_cx_branch_now() -> bool:
	if body_morph_id == BODY_MORPH.BODY_BALANCED and _jw_after_dc_pickup and _jw_after_dc_timer > 0.0:
		return true
	if body_morph_id == "" and state == State.ATTACK and str(_active_move.get("id", "")) == "d_c" and _attack_landed_this_move:
		return true
	if _combo_kind != "c" or _combo_step < 1 or _combo_reset_timer <= 0.0:
		return false
	if body_morph_id != "":
		var allowed: Array = style_cfg.get("cx_allowed_steps", [1])
		if not (_combo_step in allowed):
			return false
		if state == State.ATTACK and str(_active_move.get("id", "")) in ["c1", "c2"]:
			return true
		return _c_neutral_elapsed <= 0.34 and _last_c_step_elapsed <= 0.72
	return _c_neutral_elapsed <= 0.38

func try_strong_attack() -> void:
	if active_emote_id != "" and not active_emote_is_victory:
		cancel_emote()
	if is_dead_or_respawning:
		return
	if state == State.STUNNED and freeze_timer > 0.0:
		_accelerate_freeze_thaw(FREEZE_MASH_REDUCTION)
		return
	if _is_airborne_now() and not _can_do_air_strong():
		return
	if state == State.WAKEUP_ROLL and _wakeup_roll_timer <= 0.12:
		_wakeup_roll_timer = 0.0
		velocity.x = 0.0
		velocity.z = 0.0
		state = State.IDLE
	if state == State.CHARGING and _charge_elapsed < CHARGE_BREAK_TIME * 0.55:
		state = State.IDLE
		_charge_elapsed = 0.0
		_charge_ready_pinged = false
		_charge_telegraph_spawned = false
	if state == State.CHASE_DASH and _is_manual_v_air_chase:
		_buffered_input = "x"
		_buffer_timer = INPUT_BUFFER_GENEROUS
		return
	if state == State.ATTACK:
		if str(_active_move.get("id", "")) == "jw_heavy_cmd_grab":
			return
		var allow_bounce_cancel_x := (_bounce_hit_landed_elapsed >= 0.0)
		if (bool(_active_move.get("chain_finisher", false)) or _is_chain_finisher_attack) and not allow_bounce_cancel_x:
			return
		var cur_mv_id := str(_active_move.get("id", ""))
		if not allow_bounce_cancel_x and body_morph_id != "" and not _is_airborne_now() and (cur_mv_id in ["c1", "c2", "c3"] or (_special_mode == "dash_attack" and cur_mv_id == "d_c")):
			if not _can_trigger_cx_branch_now():
				# Fast C,C,X: the 2nd C is still waiting in the buffer behind this C, so judge C->C->X against
				# that buffered C (step + 1) and fire X right after it starts instead of silently dropping X.
				# Cancel windows are untouched: the X still has to wait for the buffered C's own chain-cancel point.
				if _buffered_input == "c" and not _queued_extra_c and cur_mv_id in ["c1", "c2", "c3"] and _combo_kind == "c" and _combo_reset_timer > 0.0:
					var cx_steps: Array = style_cfg.get("cx_allowed_steps", [1])
					if (_combo_step + 1) in cx_steps:
						_queued_x_after_c = true
				return
		if _can_chain_cancel_now("x") or _can_bounce_followup_cancel_now():
			var hit_just := _is_just_frame_window_open()
			var was_bounce_cancel_x := _can_bounce_followup_cancel_now()
			var was_finisher_x := bool(_active_move.get("chain_finisher", false)) or _is_chain_finisher_attack
			_buffered_input = ""
			_buffer_timer = 0.0
			_buffered_just_frame = false
			_bounce_hit_landed_elapsed = -1.0
			_active_move = {}
			_special_mode = ""
			if was_bounce_cancel_x and (was_finisher_x or _combo_kind != "x"):
				_combo_kind = ""
				_combo_step = 0
				_combo_reset_timer = 0.0
			if hit_just:
				_trigger_just_frame_cancel()
			state = State.IDLE
		else:
			_buffered_input = "x"
			_buffer_timer = maxf(INPUT_BUFFER_GENEROUS, 0.44)
			_buffered_just_frame = _is_just_frame_window_open()
			return
	if not (state in [State.IDLE, State.MOVE, State.DASH, State.BRAKE, State.GUARD]):
		return

	# 0) Guard Counter on X as well (works while holding V or right after releasing X+C guard)!
	if _guard_counter_timer > 0.0 and _has_enough_mp(_get_guard_counter_cost()) and state in [State.GUARD, State.IDLE, State.MOVE]:
		_start_guard_counter()
		return

	# Held item throws on X (both Power Bat & Bomb)
	if held_item_type != -1:
		_start_throw_windup()
		return

	# Dash Strong Attack (D+X)
	if not _is_airborne_now() and style_cfg.has("d_x") and (state == State.DASH or (state == State.BRAKE and (BRAKE_DURATION - _state_timer) <= 0.055)):
		_start_move(_get_accessory_basic_move(style_cfg["d_x"], "d_x", 0), "dash_x")
		return

	# Strict C->X / C->C->X Branch Launcher/Bouncer (exact cx_allowed_steps match + neutral timeout!)
	if not _is_airborne_now() and _can_trigger_cx_branch_now():
		var c_step_used := _combo_step
		var cx_mv := _get_cx_branch_move(c_step_used).duplicate()
		cx_mv["chain_finisher"] = true
		_combo_kind = ""
		_combo_step = 0
		_combo_reset_timer = 0.0
		_jw_after_dc_pickup = false
		_jw_after_dc_timer = 0.0
		_start_move(cx_mv, "cx_branch")
		return
	if not _is_airborne_now() and _combo_kind == "c":
		_combo_kind = ""
		_combo_step = 0
		_combo_reset_timer = 0.0

	# Air chase follow-up (Legacy roster ONLY — in 3-Body mode manual [V] handles Aqua air-chase, never auto-teleport on C/X!)
	if body_morph_id == "" and _chase_window_timer > 0.0 and is_instance_valid(_chase_target) and not _chase_target.is_dead_or_respawning:
		if _is_airborne_now() or (not _chase_target.is_on_floor() and _chase_target.position.y > 0.55):
			_chase_kind = "x"
			_execute_chase_followup()
			return

	if _is_airborne_now():
		if not _can_do_air_strong():
			return
		if body_morph_id == BODY_MORPH.BODY_AGILE:
			var is_jw_x := JUNGWON_PROFILE.is_jungwon(self)
			if not is_jw_x and _air_c_chain_step == 2 and not _air_x_bridge_landed:
				_air_strong_used = true
				_start_move(BODY_MORPH.get_agile_air_chain_move("air_x_bridge", body_weapon_id), "agile_air_chain")
				return
			if is_jw_x:
				_air_strong_used = true
				_air_weak_used = true
				_air_ext_phase = 3
				_start_move(JUNGWON_PROFILE.get_jungwon_air_chain_move("air_x_slam", body_weapon_id), "agile_air_chain")
				return
		if style_cfg.has("air_x"):
			_air_strong_used = true
			_air_weak_used = true
			_start_move(_get_accessory_basic_move(style_cfg["air_x"], "air_x", 0), "air_x")
		return

	var x_chain: Array = _get_x_combo_chain()
	if x_chain.is_empty():
		return
	if _combo_kind != "x" or _combo_reset_timer <= 0.0:
		_combo_step = 0
	var step_idx := clampi(_combo_step, 0, x_chain.size() - 1)
	var move: Dictionary = _apply_flagship_move_tuning(x_chain[step_idx], "x", step_idx).duplicate()
	var is_last_x := (step_idx >= x_chain.size() - 1)
	if is_last_x:
		move["chain_finisher"] = true
		_combo_kind = ""
		_combo_step = 0
		_combo_reset_timer = 0.0
	else:
		_combo_kind = "x"
		_combo_step = step_idx + 1
		_combo_reset_timer = 1.15
	_start_move(move, "ground_x")

static func _has_acc_move_method(method_name: String) -> bool:
	if _acc_move_methods_cache.is_empty():
		var scr: Script = ACC_BASIC_MOVES
		for m in scr.get_script_method_list():
			_acc_move_methods_cache[str(m.get("name", ""))] = true
	return _acc_move_methods_cache.has(method_name)

func _get_cx_branch_move(c_step_used: int) -> Dictionary:
	if body_morph_id == BODY_MORPH.BODY_BALANCED and _jw_after_dc_pickup and JUNGWON_PROFILE.is_jungwon(self):
		_jw_after_dc_pickup = false
		return JUNGWON_PROFILE.get_jungwon_cx_after_dc_move(body_weapon_id)
	_jw_after_dc_pickup = false
	if body_morph_id != "" and style_cfg.has("cx_branch"):
		return (style_cfg["cx_branch"] as Dictionary).duplicate()
	var base_x: Dictionary = style_cfg["x_combo"][0]
	var acc_col: Color = accessory_cfg.get("color", base_x.get("fx_color", Color.WHITE))
	var mv: Dictionary
	if _has_acc_move_method("get_cx_branch_move"):
		var scr: Script = ACC_BASIC_MOVES
		mv = scr.call("get_cx_branch_move", base_x, int(accessory_id), c_step_used, is_awakened, awakening_stage, acc_col)
	else:
		mv = ACC_BASIC_MOVES.customize_move(base_x, int(accessory_id), "x", 1, is_awakened, awakening_stage, acc_col)
		mv["id"] = "cx_branch"
		var prof := CharacterStyleData.get_combo_tuning_profile(accessory_id)
		if prof.has("cx_label"):
			mv["label"] = str(prof["cx_label"])
		mv["windup"] = 0.09
		mv["active"] = 0.18
		mv["recovery"] = 0.26
		mv["kb_horiz"] = 2.2
		mv["kb_vert"] = 9.2
		mv["hitstun"] = 0.94
		mv["opens_chase"] = true
	return _apply_flagship_move_tuning(mv, "cx_branch", c_step_used)

func _get_c_combo_chain() -> Array:
	var base_c_list: Array = style_cfg["c_combo"]
	if body_morph_id != "":
		return base_c_list.duplicate(true)
	var acc_col: Color = accessory_cfg.get("color", Color.WHITE)
	var chain: Array = []
	if _has_acc_move_method("get_c_combo_chain"):
		var scr: Script = ACC_BASIC_MOVES
		chain = scr.call("get_c_combo_chain", base_c_list, int(accessory_id), is_awakened, awakening_stage, acc_col)
	else:
		for i in base_c_list.size():
			chain.append(ACC_BASIC_MOVES.customize_move(base_c_list[i], int(accessory_id), "c", i, is_awakened, awakening_stage, acc_col))
	var cnt := chain.size()
	for i in cnt:
		chain[i] = _apply_flagship_move_tuning(chain[i], "c", i, cnt)
	return chain

func _get_x_combo_chain() -> Array:
	var base_x_list: Array = style_cfg["x_combo"]
	if body_morph_id != "":
		return base_x_list.duplicate(true)
	var acc_col: Color = accessory_cfg.get("color", Color.WHITE)
	var out: Array = []
	if _has_acc_move_method("get_x_combo_chain"):
		var scr: Script = ACC_BASIC_MOVES
		out = scr.call("get_x_combo_chain", base_x_list, int(accessory_id), is_awakened, awakening_stage, acc_col)
	else:
		for i in base_x_list.size():
			out.append(ACC_BASIC_MOVES.customize_move(base_x_list[i], int(accessory_id), "x", i, is_awakened, awakening_stage, acc_col))
	var cnt := out.size()
	for i in cnt:
		out[i] = _apply_flagship_move_tuning(out[i], "x", i, cnt)
	return out

func _apply_flagship_move_tuning(raw_mv: Dictionary, kind: String, step: int, c_chain_size: int = -1) -> Dictionary:
	if body_morph_id != "":
		return raw_mv
	var prof := CharacterStyleData.get_combo_tuning_profile(accessory_id)
	if prof.is_empty():
		return raw_mv
	var mv: Dictionary = raw_mv.duplicate()
	var total_c: int = c_chain_size if c_chain_size > 0 else (style_cfg.get("c_combo", []) as Array).size()
	match kind:
		"c":
			if step <= 2:
				if bool(mv.get("kneel_stagger", false)):
					mv["kb_horiz"] = minf(float(mv.get("kb_horiz", 0.30)), 0.35)
					mv["hitstun"] = clampf(float(mv.get("hitstun", 0.80)), 0.74, 0.90)
				else:
					mv["kb_horiz"] = clampf(minf(float(mv.get("kb_horiz", 0.45)), float(prof.get("c_sticky_kbh", 0.45))), 0.22, 0.55)
					mv["hitstun"] = maxf(float(mv.get("hitstun", 0.54)), float(prof.get("c_hitstun_min", 0.56)) + float(step) * 0.03)
				mv["kb_vert"] = 0.0
				mv["causes_knockdown"] = false
				var sp_m := clampf(float(prof.get("c_speed_mult", 1.0)), 0.95, 1.15)
				if accessory_id != CharacterStyleData.AccessoryId.OP_KAIDO:
					mv["windup"] = clampf(float(mv.get("windup", 0.09)) * sp_m, 0.080, 0.16)
				mv["recovery"] = clampf(float(mv.get("recovery", 0.24)) * lerpf(sp_m, 1.0, 0.45), 0.22, 0.32)
			elif step == 3 and total_c >= 5:
				if not bool(mv.get("opens_chase", false)) or accessory_id != CharacterStyleData.AccessoryId.LOL_YASUO:
					mv["kb_horiz"] = clampf(float(mv.get("kb_horiz", 0.50)), 0.28, 0.60)
					mv["kb_vert"] = 0.0
				mv["causes_knockdown"] = false
				mv["hitstun"] = maxf(float(mv.get("hitstun", 0.56)), 0.62)
				mv["recovery"] = clampf(float(mv.get("recovery", 0.26)), 0.22, 0.32)
			else:
				mv["kb_horiz"] = clampf(float(prof.get("c_finisher_kbh", 6.0)), 5.2, 6.6)
				mv["kb_vert"] = clampf(float(prof.get("c_finisher_kbv", 3.6)), 3.2, 4.0)
				mv["causes_knockdown"] = true
				mv["causes_bounce"] = bool(prof.get("c_finisher_bounce", true))
				mv["bounce_vy"] = float(prof.get("bounce_vy", 7.8))
				mv["hitstop_bonus"] = float(prof.get("finisher_hitstop_bonus", 0.018))
		"cx_branch":
			mv["windup"] = maxf(float(prof.get("cx_windup", 0.095)), 0.090)
			mv["active"] = 0.18
			mv["recovery"] = maxf(float(prof.get("cx_recovery", 0.26)), 0.24)
			mv["kb_horiz"] = clampf(float(prof.get("cx_kbh", 0.42)), 0.28, 0.55)
			mv["kb_vert"] = clampf(float(prof.get("cx_kbv", 8.8)), 8.4, 9.2)
			mv["hitstun"] = float(prof.get("cx_hitstun", 1.02))
			mv["opens_chase"] = true
			mv["causes_bounce"] = bool(prof.get("cx_bounce", false))
			mv["bounce_vy"] = float(prof.get("bounce_vy", 8.0))
			mv["hitstop_bonus"] = float(prof.get("heavy_hitstop_bonus", 0.014))
			if bool(prof.get("cx_breaks_guard_awk", false)) and is_awakened:
				mv["breaks_guard"] = true
		"x":
			if not bool(prof.get("tune_x_chain", true)):
				return mv
			if step == 0:
				mv["kb_horiz"] = 0.28
				mv["kb_vert"] = 0.0
				mv["hitstun"] = clampf(float(mv.get("hitstun", 0.82)), 0.74, 0.90)
				mv["fighter_hit_reaction"] = "kneel"
				mv["kneel_stagger"] = true
				mv["causes_knockdown"] = false
				mv["hitstop_bonus"] = float(prof.get("heavy_hitstop_bonus", 0.014))
			elif step == 1:
				mv["kb_horiz"] = clampf(float(mv.get("kb_horiz", 0.42)), 0.28, 0.55)
				mv["kb_vert"] = clampf(float(prof.get("cx_kbv", 8.8)), 8.4, 9.2)
				mv["hitstun"] = maxf(float(mv.get("hitstun", 1.02)), 1.02)
				mv["opens_chase"] = true
				mv["causes_knockdown"] = false
				mv["hitstop_bonus"] = float(prof.get("heavy_hitstop_bonus", 0.014))
			else:
				mv["kb_horiz"] = clampf(float(prof.get("x3_kbh", 6.6)), 5.8, 7.2)
				mv["kb_vert"] = clampf(float(prof.get("x3_kbv", 3.8)), 3.4, 4.4)
				mv["causes_knockdown"] = true
				mv["causes_bounce"] = true
				mv["bounce_vy"] = float(prof.get("bounce_vy", 7.8))
				mv["hitstop_bonus"] = float(prof.get("finisher_hitstop_bonus", 0.020))
		"d_c":
			mv["causes_knockdown"] = false
			mv["kb_horiz"] = clampf(float(prof.get("dc_kbh", 0.36)), 0.26, 0.45)
			mv["kb_vert"] = 0.0
			mv["hitstun"] = clampf(float(prof.get("dc_hitstun", 0.80)), 0.74, 0.90)
			mv["fighter_hit_reaction"] = "kneel"
			mv["kneel_stagger"] = true
			mv["windup"] = clampf(float(mv.get("windup", 0.095)), 0.085, 0.14)
			mv["recovery"] = clampf(float(mv.get("recovery", 0.26)), 0.23, 0.30)
		"d_x":
			mv["kb_horiz"] = clampf(float(prof.get("dx_kbh", 0.45)), 0.30, 0.60)
			mv["kb_vert"] = clampf(float(prof.get("dx_kbv", 9.0)), 8.6, 9.4)
			mv["opens_chase"] = true
			mv["causes_knockdown"] = false
			mv["causes_bounce"] = false
			mv["hitstun"] = maxf(float(mv.get("hitstun", 0.98)), 0.98)
			mv["hitstop_bonus"] = float(prof.get("heavy_hitstop_bonus", 0.015))
		"air_c":
			mv["causes_knockdown"] = false
			mv["kb_horiz"] = 0.55
			mv["kb_vert"] = 2.6
			mv["hitstun"] = maxf(float(mv.get("hitstun", 0.56)), 0.56)
		"air_x":
			mv["causes_knockdown"] = true
			mv["causes_bounce"] = true
			mv["bounce_vy"] = float(prof.get("air_x_bounce_vy", 8.0))
			mv["kb_horiz"] = clampf(float(prof.get("air_x_kbh", 0.65)), 0.35, 0.85)
			mv["kb_vert"] = -5.5
			mv["hitstun"] = float(prof.get("air_x_hitstun", 0.86))
			mv["recovery"] = clampf(float(mv.get("recovery", 0.28)), 0.24, 0.34)
			mv["hitstop_bonus"] = float(prof.get("heavy_hitstop_bonus", 0.016))
	return mv

func _is_cancelable_basic_attack() -> bool:
	return _special_mode in [
		"", "dash_attack", "air_dive", "brawler_air_c", "agile_air_chain", "esper_air_drop", "esper_air_c",
		"morph_agile_rush", "morph_agile_kick", "morph_agile_upper", "morph_agile_sand_kick", "morph_agile_zx_launch",
		"morph_bal_rush", "morph_bal_kick", "morph_bal_duck_hook", "morph_bal_zx_bounce", "morph_bal_dxc_extend", "morph_bal_vxc_extend",
		"morph_heavy_hand_clap",
		"jw_agile_air_upper", "jw_bal_dash_xc_hook", "jw_bal_zx_hook",
	]

# Re-pressing the same skill mid-motion restarted it before its motion ended (morph Z+C/Z+X were in the cancel list).
func _is_recasting_current_skill(slot_key: String) -> bool:
	if _special_mode == "":
		return false
	if str(_active_move.get("awakened_slot", "")) == slot_key:
		return true
	if body_morph_id != "" and style_cfg.has("specials"):
		var sp: Dictionary = (style_cfg["specials"] as Dictionary).get(slot_key, {}) as Dictionary
		return str(sp.get("special_mode", "")) == _special_mode
	return false

func _is_cancelable_for_special(is_ultimate_special: bool) -> bool:
	if _is_cancelable_basic_attack():
		return true
	if body_morph_id != "":
		var cur_id := str(_active_move.get("id", ""))
		if cur_id in ["c1", "c2", "c3", "x1", "x2", "cx_branch", "d_c", "d_x"]:
			return true
		if is_ultimate_special and (_special_mode.begins_with("morph_") or _special_mode.begins_with("mypage_")) and not _special_mode.ends_with("_zxc") and not _special_mode.begins_with("mypage_zxc_"):
			return true
		if _special_mode.begins_with("mypage_zc_"):
			return true
		if _special_mode in [
			"morph_agile_kick", "morph_agile_rush", "morph_agile_upper", "morph_agile_sand_kick", "morph_agile_zx_launch",
			"morph_bal_kick", "morph_bal_rush", "morph_bal_upper", "morph_bal_duck_hook", "morph_bal_zx_bounce", "morph_bal_dxc_extend", "morph_bal_vxc_extend",
			"morph_heavy_kick", "morph_heavy_rush", "morph_heavy_hand_clap", "morph_heavy_zx_pound", "morph_heavy_dxc_lockon",
		]:
			return true
	# Allow Z+C light aim starters (e.g., Yasuo Q3 Tornado, Luffy Pistol, Naruto Clones, Itachi Fireball, Kaido Bolo) to hit-cancel into Z+XC!
	if is_ultimate_special and (
		_special_mode in [
			"aim_yasuo_q3", "aim_rubber_pistol", "aim_shadow_clone", "aim_itachi_fireball", "kaido_bolo_breath",
			"awk_cyber_plasma3", "awk_gravity_blackhole", "awk_yasuo_crimson_tornado",
			"awk_leesin_storm_sonic", "awk_zed_galaxy_shuriken", "awk_lux_cosmic_bind"
		]
		or (bool(_active_move.get("awakened_skill", false)) and str(_active_move.get("awakened_slot", "")) == "a_s")
	):
		return true
	return false

func _get_attack_timings() -> Vector3:
	if _active_move.is_empty():
		return Vector3(0.14, 0.11, 0.26)
	if body_morph_id != "":
		# Full 3-body speed/weight differentiation (Agile 1.12 / Balanced 1.00 / Heavy 0.78 — zero 65% dilution!)
		var bm_spd: float = clampf(float(style_cfg.get("atk_speed_mult", 1.0)) * (1.0 + pve_cdr * 0.20), 0.72, 1.25)
		var mv_id := str(_active_move.get("id", ""))
		var mv_hits := maxi(1, int(_active_move.get("hits", 1)))
		var is_zc_poke := mv_id in ["morph_agile_sand_kick", "morph_bal_duck_hook", "morph_heavy_hand_clap"]
		var is_strong := (not is_zc_poke) and (
			bool(_active_move.get("is_strong_mp", false))
			or bool(_active_move.get("chain_finisher", false))
			or bool(_active_move.get("causes_knockdown", false))
			or bool(_active_move.get("is_special_skill", false))
			or mv_id in [
				"c3", "x1", "x2", "cx_branch", "d_x", "air_x",
				"jw_heavy_charge_homerun", "jw_heavy_cmd_grab", "jw_bal_blowback", "jw_bal_dash_xc_hook", "jw_bal_zx_hook", "jw_agile_air_upper",
				"morph_agile_zx_launch", "morph_agile_zxc", "morph_bal_zx_bounce", "morph_bal_dxc_extend", "morph_bal_vxc_extend", "morph_bal_zxc",
				"morph_heavy_zx_pound", "morph_heavy_dxc_lockon", "morph_heavy_vxc_slam", "morph_heavy_zxc",
			]
		)
		var is_heavy_body := (body_morph_id == BODY_MORPH.BODY_HEAVY)
		var is_agile_body := (body_morph_id == BODY_MORPH.BODY_AGILE)
		var raw_w := float(_active_move.get("windup", 0.145)) / bm_spd
		var raw_a := float(_active_move.get("active", 0.110)) / lerpf(1.0, bm_spd, 0.35)
		var raw_r := float(_active_move.get("recovery", 0.260)) / lerpf(1.0, bm_spd, 0.55)
		var w_min := (0.320 if is_heavy_body else (0.185 if is_agile_body else 0.235)) if is_strong else (0.230 if is_heavy_body else (0.100 if is_agile_body else 0.135))
		var w_max := (0.420 if is_heavy_body else (0.235 if is_agile_body else 0.300)) if is_strong else (0.285 if is_heavy_body else (0.135 if is_agile_body else 0.170))
		var a_min := 0.120 if is_strong else 0.085
		var a_max := (0.280 if mv_hits >= 2 else 0.155) if is_strong else 0.120
		var r_min := (0.400 if is_heavy_body else (0.195 if mv_id == "morph_agile_zx_launch" else 0.335)) if is_strong else 0.235
		var r_max := (0.500 if is_heavy_body else (0.240 if mv_id == "morph_agile_zx_launch" else 0.435)) if is_strong else 0.305
		return Vector3(
			clampf(raw_w, w_min, w_max),
			clampf(raw_a, a_min, a_max),
			clampf(raw_r, r_min, r_max)
		)
	var spd_mult: float = clampf(float(style_cfg.get("atk_speed_mult", 1.0)) * (1.0 + pve_cdr * 0.35), 0.35, 1.05)
	return Vector3(
		maxf((float(_active_move.get("windup", 0.10)) * ATTACK_TEMPO_SCALE) / spd_mult, 0.105),
		(float(_active_move.get("active", 0.15)) * 1.20) / spd_mult,
		maxf((float(_active_move.get("recovery", 0.22)) * ATTACK_TEMPO_SCALE) / spd_mult, 0.24)
	)

func _is_just_frame_window_open() -> bool:
	return _attack_landed_this_move and _just_frame_hit_elapsed >= 0.0 and _just_frame_hit_elapsed <= JUST_FRAME_WINDOW

func _trigger_just_frame_cancel(grace: float = 0.30) -> void:
	_just_frame_hit_elapsed = -1.0
	_just_frame_armed = true
	_just_frame_cancel_grace = grace
	combo_just_count += 1
	last_just_frame_timer = 0.85
	SfxHelper.play(vfx_parent, "cancel_flash", -7.0, 1.48)
	_hud_dirty = true

func _can_dash_cancel_now() -> bool:
	if state != State.ATTACK or (not is_on_floor() and _is_airborne_now()) or _active_move.is_empty():
		return false
	if _can_bounce_followup_cancel_now():
		return true
	var is_jw_bal := (body_morph_id == BODY_MORPH.BODY_BALANCED and JUNGWON_PROFILE.is_jungwon(self))
	var mv_id := str(_active_move.get("id", ""))
	var max_dc := 3 if (is_jw_bal and mv_id in ["jw_bal_dash_xc_hook", "morph_bal_dxc_extend"]) else (2 if is_jw_bal else MAX_COMBO_DASH_CANCELS)
	if combo_dash_cancels_used >= max_dc:
		return false
	if not _attack_landed_this_move:
		return false
	if not (mv_id in ["c2", "c3", "c4", "cx_branch", "x1", "x2", "d_c", "d_x", "jw_bal_dash_xc_hook", "jw_bal_zx_hook", "morph_bal_dxc_extend", "morph_bal_zx_bounce", "morph_agile_zx_launch"] or (is_jw_bal and mv_id == "c1")):
		return false
	if mv_id == "morph_agile_zx_launch" and _attack_landed_this_move and _just_frame_hit_elapsed >= 0.085:
		return true
	var total_hits := maxi(1, int(_active_move.get("hits", 1)))
	var hits_finished := (_attack_hit_done if total_hits <= 1 else (_multi_hit_stage >= total_hits))
	if hits_finished and (mv_id == "d_c" or (is_jw_bal and mv_id in ["c1", "cx_branch"])):
		return true
	if hits_finished and _is_just_frame_window_open():
		return true
	var t := _get_attack_timings()
	return hits_finished and _attack_elapsed >= t.x + t.y * 0.50

func _can_chain_cancel_now(_next_kind: String) -> bool:
	if state != State.ATTACK or not _is_cancelable_basic_attack() or _active_move.is_empty():
		return false
	if _can_bounce_followup_cancel_now():
		return true
	if bool(_active_move.get("chain_finisher", false)) or _is_chain_finisher_attack:
		return false
	var t := _get_attack_timings()
	var windup := t.x
	var active := t.y
	var recovery := t.z
	var prof := CharacterStyleData.get_combo_tuning_profile(accessory_id)
	var hit_ratio := float(prof.get("hit_cancel_ratio", 0.20))
	var total_hits := maxi(1, int(_active_move.get("hits", 1)))
	if _special_mode == "morph_agile_zx_launch" and _attack_landed_this_move and _just_frame_hit_elapsed >= 0.085:
		return true
	if _special_mode == "agile_air_chain" and _attack_landed_this_move and _attack_hit_done:
		return _attack_elapsed >= windup + active * 0.55
	if _special_mode == "air_dive" and is_on_floor():
		var ax_ratio := float(prof.get("air_x_cancel_ratio", 0.28))
		return _attack_elapsed >= windup + active + recovery * (ax_ratio if _attack_landed_this_move else 0.40)
	if _attack_landed_this_move:
		var hits_finished := (_attack_hit_done if (_special_mode == "" or total_hits <= 1) else (_multi_hit_stage >= total_hits))
		if body_morph_id != "":
			# Crisp 4-6F follow-through exposure on ground hit so chains connect smoothly without feeling sluggish!
			return hits_finished and _attack_elapsed >= windup + active + maxf(recovery * 0.22, 0.065)
		if hits_finished and (_is_just_frame_window_open() or _attack_elapsed >= windup + active + recovery * hit_ratio):
			return true
		return _attack_elapsed >= windup + active + recovery * hit_ratio
	if body_morph_id != "":
		return _attack_elapsed >= windup + active + maxf(recovery * 0.34, 0.095)
	return _attack_elapsed >= windup + active + recovery * 0.34

func _can_special_cancel_now(is_ultimate_special: bool) -> bool:
	if state != State.ATTACK or not _is_cancelable_for_special(is_ultimate_special) or _active_move.is_empty():
		return false
	if _special_mode == "air_dive" and not is_on_floor():
		return false
	var t := _get_attack_timings()
	var windup := t.x
	var active := t.y
	var recovery := t.z
	var prof := CharacterStyleData.get_combo_tuning_profile(accessory_id)
	var sp_ratio := float(prof.get("special_cancel_ratio", 0.18))
	var total_hits := maxi(1, int(_active_move.get("hits", 1)))
	if _attack_landed_this_move:
		if _special_mode == "morph_agile_zx_launch" and _just_frame_hit_elapsed >= 0.085:
			return true
		if body_morph_id != "" and _can_bounce_followup_cancel_now():
			return true
		var hits_finished := (_attack_hit_done if total_hits <= 1 else (_multi_hit_stage >= total_hits))
		if body_morph_id != "" and is_ultimate_special and hits_finished and _attack_elapsed >= windup + active * 0.45:
			return true
		if hits_finished and _is_just_frame_window_open():
			return true
		if _is_cancelable_basic_attack() and _attack_elapsed >= windup + active * 0.62:
			return true
		return _attack_elapsed >= windup + active + recovery * sp_ratio
	return _attack_elapsed >= windup + active + recovery * 0.52

func _can_jump_cancel_now() -> bool:
	if state != State.ATTACK or not is_on_floor() or _active_move.is_empty():
		return false
	if _can_bounce_followup_cancel_now():
		return true
	var t := _get_attack_timings()
	var mv_id := str(_active_move.get("id", ""))
	if _attack_landed_this_move and (
		mv_id in ["c3", "c4", "cx_branch", "x1", "x2", "d_c", "d_x", "morph_agile_charge_launch", "morph_agile_kick", "morph_agile_rush", "morph_agile_upper", "morph_agile_zx_launch", "morph_bal_kick", "morph_bal_rush", "morph_bal_charge_bounce"]
		or (body_morph_id == BODY_MORPH.BODY_AGILE and mv_id in ["c1", "c2"])
	):
		if mv_id == "morph_agile_zx_launch" and _just_frame_hit_elapsed >= 0.085:
			return true
		var total_hits := maxi(1, int(_active_move.get("hits", 1)))
		var hits_finished := (_attack_hit_done if total_hits <= 1 else (_multi_hit_stage >= total_hits))
		if hits_finished and _is_just_frame_window_open():
			return true
		var jc_ratio := 0.22 if bool(_active_move.get("opens_chase", false)) else 0.50
		return _attack_elapsed >= t.x + t.y * jc_ratio
	if _special_mode == "air_dive":
		return _attack_elapsed >= t.x + t.y + t.z * 0.25
	return false

func _trigger_cancel_flash() -> void:
	var col: Color = accessory_cfg.get("color", style_cfg.get("color", Color.WHITE))
	VfxHelper.spawn_shockwave_ring(vfx_parent, global_position + Vector3(0.0, 0.9, 0.0), col.lightened(0.35), 0.25, 2.6, 0.16)
	SfxHelper.play(vfx_parent, "cancel_flash", -11.0, randf_range(0.96, 1.08))
	if (_is_aiming() or _aim_was_active) and is_instance_valid(_aim_locked_target) and not _aim_locked_target.is_dead_or_respawning:
		var to_t := _aim_locked_target.global_position - global_position
		to_t.y = 0.0
		if to_t.length_squared() > 0.01:
			facing_dir = to_t.normalized()
			_update_visual_facing()

func _get_accessory_basic_move(base_move: Dictionary, kind: String, step: int) -> Dictionary:
	if body_morph_id != "":
		return base_move.duplicate()
	var acc_col: Color = accessory_cfg.get("color", base_move.get("fx_color", Color.WHITE))
	var mv: Dictionary = ACC_BASIC_MOVES.customize_move(base_move, int(accessory_id), kind, step, is_awakened, awakening_stage, acc_col)
	return _apply_flagship_move_tuning(mv, kind, step)

func _start_guard_counter() -> void:
	_consume_mp(_get_guard_counter_cost())
	_guard_counter_timer = 0.0
	invincible_timer = maxf(invincible_timer, 0.36)
	_special_mode = "guard_counter"
	_active_move = {
		"id": "guard_counter",
		"label": "가드 반격!",
		"damage": 5.8,
		"windup": 0.05,
		"active": 0.18,
		"recovery": 0.24,
		"kb_horiz": 15.5,
		"kb_vert": 5.2,
		"hitstun": 0.72,
		"radius": 2.75,
		"is_strong_mp": false,
		"gains_mp": false,
		"opens_chase": false,
		"spawns_projectile": false,
		"breaks_guard": false,
		"causes_knockdown": true,
		"fx_color": Color(1.0, 0.88, 0.22),
	}
	VfxHelper.spawn_shockwave_ring(vfx_parent, global_position + Vector3(0.0, 0.9, 0.0), Color(1.0, 0.88, 0.22), 0.4, 4.4, 0.26)
	VfxHelper.spawn_damage_popup(vfx_parent, global_position, "COUNTER!", Color(1.0, 0.9, 0.25))
	SfxHelper.play(self, "guard_counter", -4.5)
	if camera_rig:
		camera_rig.add_fov_punch(4.5)
	stats_changed.emit()
	_begin_attack_state()

func get_aim_point(default_dist: float = 4.8) -> Vector3:
	if _is_aiming() or _aim_was_active:
		if is_instance_valid(_aim_locked_target) and not _aim_locked_target.is_dead_or_respawning:
			return _aim_locked_target.global_position
		if _aim_was_active and aim_cursor_pos.is_finite() and not aim_cursor_pos.is_zero_approx():
			return aim_cursor_pos
		var front_t := _find_enemy_in_direction(facing_dir, maxf(default_dist, 5.5))
		if is_instance_valid(front_t):
			return front_t.global_position
	return global_position + facing_dir * default_dist

func _get_locked_aim_point(default_dist: float = 5.5) -> Vector3:
	if _has_locked_aim_point:
		return _locked_aim_point
	return get_aim_point(default_dist)

func _find_safe_blink_pos(target_pos: Vector3, desired_pos: Vector3, max_drop: float = 2.4) -> Vector3:
	var w3d := get_world_3d()
	if w3d == null:
		return desired_pos
	var space_state := w3d.direct_space_state
	if space_state == null:
		return desired_pos
	var base_dir := target_pos - desired_pos
	base_dir.y = 0.0
	if base_dir.length_squared() < 0.001:
		base_dir = facing_dir
	else:
		base_dir = base_dir.normalized()
	var candidates: Array[Vector3] = [
		desired_pos,
		target_pos + base_dir * 1.45,
		target_pos + base_dir.rotated(Vector3.UP, PI * 0.5) * 1.45,
		target_pos + base_dir.rotated(Vector3.UP, -PI * 0.5) * 1.45,
		target_pos,
		global_position,
	]
	for c in candidates:
		var from_p := Vector3(c.x, maxf(c.y, target_pos.y) + 1.8, c.z)
		var to_p := Vector3(c.x, c.y - max_drop, c.z)
		var q := PhysicsRayQueryParameters3D.create(from_p, to_p)
		q.collision_mask = 1
		var hit := space_state.intersect_ray(q)
		if not hit.is_empty():
			var floor_y: float = hit["position"].y
			var out := c
			out.y = maxf(c.y, floor_y + 0.05)
			return out
	return global_position

func _find_magnet_target(cursor: Vector3, max_dist: float, snap_radius: float = 2.2) -> FighterBase:
	var best: FighterBase = null
	var best_d := snap_radius
	for node in get_tree().get_nodes_in_group("fighters"):
		if node == self or not is_instance_valid(node) or is_allied_with(node):
			continue
		var f := node as FighterBase
		if f == null or f.is_dead_or_respawning:
			continue
		if global_position.distance_to(f.global_position) > max_dist + 0.5:
			continue
		var d := Vector2(cursor.x - f.global_position.x, cursor.z - f.global_position.z).length()
		if d <= best_d:
			best_d = d
			best = f
	return best

func _find_enemy_in_direction(dir_n: Vector3, max_dist: float, exclude: FighterBase = null, range_3d: bool = false, min_dot: float = MICRO_LOCK_COS_LIMIT) -> FighterBase:
	# range_3d: gate max_dist on true 3D distance (same reach as _find_nearest_enemy) instead of flat distance.
	# Default min_dot = MICRO_LOCK_COS_LIMIT (cos(37.5 deg) ≈ 0.793353 -> front 75-deg cone).
	var flat_dir := Vector3(dir_n.x, 0.0, dir_n.z)
	if flat_dir.length_squared() < 0.001:
		flat_dir = Vector3.FORWARD
	else:
		flat_dir = flat_dir.normalized()
	var best: FighterBase = null
	var best_score := -1.0
	for node in get_tree().get_nodes_in_group("fighters"):
		if node == self or node == exclude or not is_instance_valid(node) or is_allied_with(node):
			continue
		var f := node as FighterBase
		if f == null or f.is_dead_or_respawning:
			continue
		if range_3d and global_position.distance_to(f.global_position) > max_dist:
			continue
		var to_f := f.global_position - global_position
		to_f.y = 0.0
		var d := to_f.length()
		if d < 0.05 or d > max_dist:
			continue
		var dot := flat_dir.dot(to_f / d)
		if dot >= min_dot:
			var score := dot * 2.0 - (d / maxf(max_dist, 1.0)) * 0.5
			if score > best_score:
				best_score = score
				best = f
	return best

func update_aim_lock_on(delta: float = 0.016) -> void:
	if not (state in [State.IDLE, State.MOVE, State.AIMING]):
		return
	# Authentic GetAmped Z Lock-On: stationary stance, crisp auto-lock on nearest enemy,
	# direction keys switch lock target or smoothly steer manual aim cursor within TEC range!
	_aim_anim_t += delta
	_aim_switch_cd = maxf(0.0, _aim_switch_cd - delta)
	var max_r := get_aim_range()
	var aim_in := _get_aim_input_vector()
	var prev_locked := _aim_locked_target

	if not _aim_was_active:
		_aim_was_active = true
		_aim_manual_mode = false
		_aim_locked_target = _find_enemy_in_direction(facing_dir, max_r)  # front cone only: Z never spins you to an enemy behind
		if is_instance_valid(_aim_locked_target):
			aim_cursor_pos = _aim_locked_target.global_position
		else:
			aim_cursor_pos = global_position + facing_dir * minf(4.8, max_r)
	else:
		if aim_in.length_squared() > 0.04:
			var dir_n := aim_in.normalized()
			var switched := false
			if _aim_switch_cd <= 0.0:
				var other := _find_enemy_in_direction(dir_n, max_r, _aim_locked_target, false, 0.45)
				if is_instance_valid(other):
					_aim_locked_target = other
					_aim_manual_mode = false
					_aim_switch_cd = 0.22
					switched = true
			if not switched:
				var keep_lock := false
				if not _aim_manual_mode and is_instance_valid(_aim_locked_target) and not _aim_locked_target.is_dead_or_respawning:
					var to_cur_t := _aim_locked_target.global_position - global_position
					to_cur_t.y = 0.0
					if to_cur_t.length() <= max_r + 1.0 and to_cur_t.length() > 0.05 and dir_n.dot(to_cur_t.normalized()) >= 0.45:
						keep_lock = true
				if keep_lock:
					aim_cursor_pos = _aim_locked_target.global_position
				else:
					_aim_manual_mode = true
					_aim_locked_target = null
					var next_cur := aim_cursor_pos + dir_n * (11.5 * delta)
					next_cur.y = global_position.y
					var off := Vector2(next_cur.x - global_position.x, next_cur.z - global_position.z)
					if off.length() > max_r:
						off = off.normalized() * max_r
					aim_cursor_pos = Vector3(global_position.x + off.x, global_position.y, global_position.z + off.y)
					var magnet := _find_magnet_target(aim_cursor_pos, max_r, 1.8)
					if is_instance_valid(magnet):
						_aim_locked_target = magnet
						_aim_manual_mode = false
						aim_cursor_pos = magnet.global_position
					else:
						facing_dir = facing_dir.lerp(dir_n, clampf(delta * 18.0, 0.0, 1.0)).normalized()
			else:
				aim_cursor_pos = _aim_locked_target.global_position
		else:
			if not _aim_manual_mode and is_instance_valid(_aim_locked_target) and not _aim_locked_target.is_dead_or_respawning and global_position.distance_to(_aim_locked_target.global_position) <= max_r + 1.2:
				aim_cursor_pos = _aim_locked_target.global_position
			elif _aim_manual_mode and Vector2(aim_cursor_pos.x - global_position.x, aim_cursor_pos.z - global_position.z).length() <= max_r + 1.0:
				var m_t := _find_magnet_target(aim_cursor_pos, max_r, 1.6)
				if is_instance_valid(m_t):
					_aim_locked_target = m_t
					_aim_manual_mode = false
					aim_cursor_pos = m_t.global_position
			else:
				_aim_manual_mode = false
				_aim_locked_target = _find_enemy_in_direction(facing_dir, max_r)  # front cone only: Z never spins you to an enemy behind
				if is_instance_valid(_aim_locked_target):
					aim_cursor_pos = _aim_locked_target.global_position
				else:
					aim_cursor_pos = global_position + facing_dir * minf(4.8, max_r)

	if is_instance_valid(_aim_locked_target) and _aim_locked_target != prev_locked:
		SfxHelper.play(vfx_parent, "ukemi", -14.0, 1.75)

	var to_cur := aim_cursor_pos - global_position
	to_cur.y = 0.0
	if to_cur.length_squared() > 0.01 and state in [State.IDLE, State.MOVE, State.AIMING]:
		facing_dir = to_cur.normalized()

	var is_locked := is_instance_valid(_aim_locked_target)
	var col := Color(0.22, 0.96, 1.0, 0.96) if is_locked else Color(0.28, 0.88, 1.0, 0.78)

	# Keep range perimeter ring & trajectory dots hidden (clean arcade lock-on!)
	if aim_range_ring:
		aim_range_ring.visible = false
	for d in aim_dots:
		d.visible = false

	# 1) Crisp Pulsing Under-Foot Cyan-Gold Lock-On Brackets at locked target / aim cursor
	if aim_ring:
		aim_ring.visible = true
		aim_ring.global_position = Vector3(aim_cursor_pos.x, aim_cursor_pos.y + 0.10, aim_cursor_pos.z)
		aim_ring.rotate_y(delta * (3.6 if is_locked else 1.8))
		var pulse := 1.0 + sin(_aim_anim_t * 10.0) * (0.11 if is_locked else 0.04)
		aim_ring.scale = Vector3(pulse, 1.0, pulse)
		if _aim_ring_mat:
			_aim_ring_mat.albedo_color = col
			_aim_ring_mat.emission = Color(col.r, col.g, col.b)

	# 2) Crisp Rotating Cyan-Gold Diamond Target Ring above locked target
	if aim_crosshair:
		if is_locked:
			aim_crosshair.visible = true
			var bob := sin(_aim_anim_t * 9.5) * 0.14
			aim_crosshair.global_position = _aim_locked_target.global_position + Vector3(0.0, 2.45 + bob, 0.0)
			aim_crosshair.rotate_y(delta * 4.5)
		else:
			aim_crosshair.visible = false

	# 3) Thin Cyan-Gold Laser Sight Line between fighter and target/cursor while Z is held
	if _aim_line:
		var line_start := global_position + Vector3(0.0, 0.88, 0.0)
		var line_end := (
			_aim_locked_target.global_position + Vector3(0.0, 0.88, 0.0)
			if is_locked
			else Vector3(aim_cursor_pos.x, global_position.y + 0.88, aim_cursor_pos.z)
		)
		var diff := line_end - line_start
		var dist := diff.length()
		if dist > 0.25 and diff.is_finite():
			_aim_line.visible = true
			_aim_line.global_position = (line_start + line_end) * 0.5
			_aim_line.scale = Vector3(1.0, 1.0, dist)
			if absf(diff.normalized().dot(Vector3.UP)) < 0.99:
				_aim_line.look_at(line_end, Vector3.UP)
			if _aim_line_mat:
				_aim_line_mat.albedo_color = Color(0.24, 0.96, 1.0, 0.82 if is_locked else 0.45)
				_aim_line_mat.emission = Color(0.24, 0.96, 1.0)
		else:
			_aim_line.visible = false

func set_aim_visual(show_ring: bool) -> void:
	if not show_ring:
		_aim_was_active = false
		_aim_manual_mode = false
		_aim_locked_target = null
		if aim_range_ring: aim_range_ring.visible = false
		if aim_ring: aim_ring.visible = false
		if aim_crosshair: aim_crosshair.visible = false
		if _aim_line: _aim_line.visible = false
		for d in aim_dots:
			d.visible = false

func _resolve_special_slot_move(slot_key: String, ctx: Dictionary = {}) -> Dictionary:
	var eff_acc := get_effective_skill_accessory_id()
	var mv: Dictionary = {}
	if decoupled_skill_slots.has(slot_key):
		var override_id := str(decoupled_skill_slots[slot_key])
		mv = SKILL_REGISTRY.get_skill_by_id(override_id, ctx)
		if not mv.is_empty():
			mv["decoupled_override"] = true
	if mv.is_empty():
		mv = SKILL_REGISTRY.get_slot_move(eff_acc, slot_key, ctx)
	if not mv.is_empty():
		var src_acc := int(mv.get("source_accessory_id", eff_acc))
		mv["source_accessory_id"] = src_acc
		if not mv.has("acc_vfx_tag"):
			mv["acc_vfx_tag"] = str(mv.get("id", ""))
	return mv

func _try_prepare_awakened_move(slot_key: String) -> bool:
	if not is_awakened or body_morph_id != "" or decoupled_skill_slots.has(slot_key):
		return false
	var eff_acc := get_effective_skill_accessory_id()
	var awk_map: Dictionary = CharacterStyleData.get_awakened_moves(eff_acc)
	if awk_map.is_empty() or not awk_map.has(slot_key):
		return false
	var raw_entry = awk_map.get(slot_key, null)
	if not (raw_entry is Dictionary) or (raw_entry as Dictionary).is_empty():
		return false
	var mv: Dictionary = (raw_entry as Dictionary).duplicate(true)
	var mode_name := str(mv.get("special_mode", mv.get("mode", "")))
	if mode_name == "":
		mode_name = "awk_%s_%d" % [slot_key, eff_acc]
	if not mv.has("label") and mv.has("name"):
		mv["label"] = str(mv["name"])
	if not mv.has("breaks_guard") and mv.has("guard_break"):
		mv["breaks_guard"] = bool(mv["guard_break"])
	if bool(mv.get("super_armor", false)) or slot_key == "a_x":
		mv["hyper_armor"] = true
	if slot_key == "a_x":
		mv["breaks_guard"] = true
		if mode_name != "ice_age":
			mv["causes_knockdown"] = true
	if eff_acc == CharacterStyleData.AccessoryId.RASENGAN_SCROLL and slot_key == "a_x":
		# Legacy verify_combat.gd strictly asserts bijuu_id == "z_bijuu_beam" on awakened Naruto Z+XC
		mv["id"] = "z_bijuu_beam"
	mv["passthrough"] = bool(mv.get("passthrough", false))
	mv["awakened_skill"] = true
	mv["awakened_slot"] = slot_key
	mv["special_mode"] = mode_name
	mv["source_accessory_id"] = eff_acc
	if not mv.has("hitstop_bonus"):
		mv["hitstop_bonus"] = 0.036 if slot_key == "a_x" else (0.024 if slot_key in ["a_b", "d_x", "j_x"] else 0.016)
	_special_mode = mode_name
	_active_move = mv
	_begin_attack_state()
	return true

func _is_leesin_q2_ready() -> bool:
	if body_morph_id != "":
		return false
	var uses_leesin := (
		get_effective_skill_accessory_id() == CharacterStyleData.AccessoryId.LOL_LEESIN
		or str(decoupled_skill_slots.get("a_s", "")) == "a_s_leesin_q"
	)
	return (
		uses_leesin
		and sonic_mark_timer > 0.0
		and is_instance_valid(sonic_mark_target)
		and not sonic_mark_target.is_dead_or_respawning
	)

func try_aim_weak() -> void:
	if active_emote_id != "" and not active_emote_is_victory:
		cancel_emote()
	if is_dead_or_respawning:
		return
	var leesin_q2_now := _is_leesin_q2_ready()
	var cost := 0.0 if leesin_q2_now else _get_aim_weak_cost()
	if state == State.ATTACK:
		if _is_recasting_current_skill("a_s"):
			return
		if not _has_enough_mp(cost):
			_notify_insufficient_mp(cost)
			return
		if _is_cancelable_for_special(false):
			if _can_special_cancel_now(false):
				var hit_just := _is_just_frame_window_open()
				_combo_cancel_chain = true
				_buffered_input = ""
				_buffer_timer = 0.0
				_buffered_just_frame = false
				_active_move = {}
				_special_mode = ""
				if hit_just:
					_trigger_just_frame_cancel()
				else:
					_just_frame_hit_elapsed = -1.0
				_trigger_cancel_flash()
				state = State.AIMING if _is_aiming() else State.IDLE
			else:
				_buffered_input = "aim_c"
				_buffer_timer = 0.44
				_buffered_just_frame = _is_just_frame_window_open()
				return
		else:
			return
	if not (state in [State.IDLE, State.MOVE, State.AIMING, State.DASH, State.BRAKE, State.GUARD]):
		return
	if cost > 0.0 and not _consume_mp(cost):
		_notify_insufficient_mp(cost)
		try_weak_attack()
		return
	var aim_pt := sonic_mark_target.global_position if leesin_q2_now else get_aim_point(5.5)
	var to_at := aim_pt - global_position
	to_at.y = 0.0
	if to_at.length_squared() > 0.01:
		facing_dir = to_at.normalized()
		_update_visual_facing()
	SfxHelper.play(vfx_parent, "special", -9.0, 1.32 if leesin_q2_now else 1.25)

	var mp_zc_id := _get_active_mypage_skill_id("skill_zc")
	if mp_zc_id != "":
		var mp_zc_mv := _build_mypage_skill_move("skill_zc", mp_zc_id)
		if not mp_zc_mv.is_empty():
			_special_mode = str(mp_zc_mv.get("special_mode", ""))
			_active_move = mp_zc_mv
			_begin_attack_state()
			return
	if body_morph_id != "" and style_cfg.has("specials"):
		var bm_zc: Dictionary = (style_cfg["specials"] as Dictionary).get("a_s", {}) as Dictionary
		if not bm_zc.is_empty():
			_special_mode = str(bm_zc.get("special_mode", ""))
			_active_move = bm_zc.duplicate(true)
			_begin_attack_state()
			return

	if is_awakened and not decoupled_skill_slots.has("a_s"):
		if leesin_q2_now:
			_special_mode = "aim_leesin_q2"
			_active_move = {
				"id": "awk_a_s_leesin_q2",
				"label": "[각성] 뇌룡 공명의 일격(Q2)!",
				"awakened_skill": true,
				"awakened_slot": "a_s",
				"damage": 8.2,
				"windup": 0.05,
				"active": 0.36,
				"recovery": 0.22,
				"kb_horiz": 16.0,
				"kb_vert": 6.4,
				"hitstun": 0.90,
				"radius": 3.0,
				"is_strong_mp": false,
				"gains_mp": false,
				"opens_chase": true,
				"spawns_projectile": false,
				"breaks_guard": true,
				"hitstop_bonus": 0.024,
				"fx_color": Color(0.32, 0.92, 1.0),
			}
			velocity.y = maxf(velocity.y, 3.6)
			_begin_attack_state()
			return
		if _try_prepare_awakened_move("a_s"):
			return

	var yasuo_q3_charged := (_yasuo_q_stacks >= 2)
	var mv := _resolve_special_slot_move("a_s", {"yasuo_q3_charged": yasuo_q3_charged, "leesin_q2_ready": leesin_q2_now})
	if mv.is_empty():
		return
	_special_mode = str(mv.get("special_mode", ""))
	_active_move = mv
	if str(mv.get("id", "")) == "a_s_yasuo_q3" and yasuo_q3_charged:
		_yasuo_q_stacks = 0
		_yasuo_q_timer = 0.0
	if _special_mode == "aim_leesin_q2":
		velocity.y = maxf(velocity.y, 3.2)
	_begin_attack_state()

func try_aim_strong() -> void:
	if active_emote_id != "" and not active_emote_is_victory:
		cancel_emote()
	if is_dead_or_respawning:
		return
	if _is_leesin_q2_ready() and get_effective_skill_accessory_id() == CharacterStyleData.AccessoryId.LOL_LEESIN:
		try_aim_weak()
		return
	var cost := _get_aim_strong_cost()
	if state == State.ATTACK:
		if _is_recasting_current_skill("a_b"):
			return
		if not _has_enough_mp(cost):
			_notify_insufficient_mp(cost)
			return
		if _is_cancelable_for_special(false):
			if _can_special_cancel_now(false):
				var hit_just := _is_just_frame_window_open()
				_combo_cancel_chain = true
				_buffered_input = ""
				_buffer_timer = 0.0
				_buffered_just_frame = false
				_active_move = {}
				_special_mode = ""
				if hit_just:
					_trigger_just_frame_cancel()
				else:
					_just_frame_hit_elapsed = -1.0
				_trigger_cancel_flash()
				state = State.AIMING if _is_aiming() else State.IDLE
			else:
				_buffered_input = "aim_x"
				_buffer_timer = 0.28
				_buffered_just_frame = _is_just_frame_window_open()
				return
		else:
			return
	if not (state in [State.IDLE, State.MOVE, State.AIMING, State.DASH, State.BRAKE, State.GUARD]):
		return
	if not _consume_mp(cost):
		_notify_insufficient_mp(cost)
		try_strong_attack()
		return
	var aim_pt := get_aim_point(5.5)
	var to_at := aim_pt - global_position
	to_at.y = 0.0
	if to_at.length_squared() > 0.01:
		facing_dir = to_at.normalized()
		_update_visual_facing()
	SfxHelper.play(vfx_parent, "special", -7.0, 0.95)

	var mp_zx_id := _get_active_mypage_skill_id("skill_zx")
	if mp_zx_id != "":
		var mp_zx_mv := _build_mypage_skill_move("skill_zx", mp_zx_id)
		if not mp_zx_mv.is_empty():
			_special_mode = str(mp_zx_mv.get("special_mode", ""))
			_active_move = mp_zx_mv
			_begin_attack_state()
			return
	if body_morph_id != "" and style_cfg.has("specials"):
		var bm_zx: Dictionary = (style_cfg["specials"] as Dictionary).get("a_b", {}) as Dictionary
		if not bm_zx.is_empty():
			_special_mode = str(bm_zx.get("special_mode", ""))
			_active_move = bm_zx.duplicate(true)
			if _special_mode == "morph_bal_zx_bounce":
				# Athletic mini-hop + lunge when following up an airborne bounced foe (e.g. CCX -> ZX) so Balanced leaps UP to slam them down!
				var near_bzx := _find_nearest_enemy(3.2)
				if is_instance_valid(near_bzx) and not near_bzx.is_dead_or_respawning and near_bzx.global_position.y > 0.45:
					var to_bz := near_bzx.global_position - global_position
					to_bz.y = 0.0
					if to_bz.length_squared() > 0.002:
						facing_dir = to_bz.normalized()
						_update_visual_facing()
					velocity.y = clampf((near_bzx.global_position.y - global_position.y) * 4.2 + 4.8, 4.6, 8.8)
					var hop_lunge := clampf((to_bz.length() - 0.85) * 5.2, 2.2, 6.8)
					velocity.x = facing_dir.x * hop_lunge
					velocity.z = facing_dir.z * hop_lunge
			_begin_attack_state()
			return

	if _try_prepare_awakened_move("a_b"):
		return

	var mv := _resolve_special_slot_move("a_b")
	if mv.is_empty():
		return
	_special_mode = str(mv.get("special_mode", ""))
	_active_move = mv
	_begin_attack_state()

func _is_active_ultimate_move() -> bool:
	if _active_move.is_empty():
		return false
	return bool(_active_move.get("is_ultimate", false)) or _special_mode.ends_with("_zxc") or _special_mode.begins_with("mypage_zxc_")

func _build_mypage_skill_move(slot: String, skill_id: String) -> Dictionary:
	var meta := MY_PAGE_STORE.get_skill_meta(slot, skill_id)
	var col: Color = meta.get("accent", Color(1.0, 0.72, 0.20)) as Color
	var lbl := str(meta.get("label", "필살기"))
	var mp_c := float(meta.get("mp_cost", 30.0))
	match skill_id:
		"zc_shock_pulse":
			return {
				"id": "a_s_mp_shock", "label": lbl + "!", "special_mode": "mypage_zc_shock_pulse",
				"damage": 4.8, "windup": 0.08, "active": 0.16, "recovery": 0.18,
				"kb_horiz": 6.5, "kb_vert": 1.2, "hitstun": 0.48, "radius": 3.4,
				"mp_cost": mp_c, "gains_mp": false, "opens_chase": false, "spawns_projectile": false,
				"fx_color": col, "motion_style": "bal_push_kick", "vfx_element": "martial_impact",
			}
		"zc_gravity_field":
			return {
				"id": "a_s_mp_grav", "label": lbl + "!", "special_mode": "mypage_zc_gravity_field",
				"damage": 5.2, "windup": 0.10, "active": 0.18, "recovery": 0.20,
				"kb_horiz": 1.5, "kb_vert": 0.6, "hitstun": 0.62, "radius": 3.6,
				"mp_cost": mp_c, "gains_mp": false, "opens_chase": false, "spawns_projectile": false,
				"fx_color": col, "motion_style": "heavy_hand_clap", "vfx_element": "martial_impact",
			}
		"zc_counter_step":
			return {
				"id": "a_s_mp_step", "label": lbl + "!", "special_mode": "mypage_zc_counter_step",
				"damage": 5.4, "windup": 0.07, "active": 0.16, "recovery": 0.18,
				"kb_horiz": 5.0, "kb_vert": 1.4, "hitstun": 0.56, "radius": 2.9,
				"mp_cost": mp_c, "gains_mp": false, "opens_chase": false, "spawns_projectile": false,
				"fx_color": col, "motion_style": "bal_duck_hook", "vfx_element": "martial_impact",
			}
		"zx_rising_drive":
			return {
				"id": "a_b_mp_rise", "label": lbl + "!", "special_mode": "mypage_zx_rising_drive",
				"damage": 6.4, "windup": 0.09, "active": 0.18, "recovery": 0.22,
				"kb_horiz": 2.4, "kb_vert": 10.6, "hitstun": 0.78, "radius": 2.9,
				"mp_cost": mp_c, "gains_mp": false, "opens_chase": body_morph_id == BODY_MORPH.BODY_AGILE,
				"spawns_projectile": false, "fx_color": col, "motion_style": "sky_kick_launch", "vfx_element": "martial_impact",
			}
		"zx_chase_rush":
			return {
				"id": "a_b_mp_rush", "label": lbl + "!", "special_mode": "mypage_zx_chase_rush",
				"damage": 7.2, "hits": 2, "windup": 0.08, "active": 0.24, "recovery": 0.22,
				"kb_horiz": 6.0, "kb_vert": 3.4, "hitstun": 0.72, "radius": 3.0,
				"mp_cost": mp_c, "gains_mp": false, "opens_chase": body_morph_id == BODY_MORPH.BODY_AGILE,
				"spawns_projectile": false, "fx_color": col, "motion_style": "agile_double_kick", "vfx_element": "martial_impact",
			}
		"zx_bound_crush":
			return {
				"id": "a_b_mp_bound", "label": lbl + "!", "special_mode": "mypage_zx_bound_crush",
				"damage": 6.8, "windup": 0.11, "active": 0.18, "recovery": 0.22,
				"kb_horiz": 2.2, "kb_vert": 2.4, "hitstun": 0.80, "radius": 3.0,
				"causes_bounce": true, "bounce_vy": 8.6, "mp_cost": mp_c, "gains_mp": false,
				"opens_chase": false, "spawns_projectile": false, "fx_color": col,
				"motion_style": "bounce_axe_slam", "vfx_element": "martial_impact",
			}
		"zxc_quake_homerun":
			return {
				"id": "z_mp_quake", "label": lbl + "!!", "special_mode": "mypage_zxc_quake_homerun",
				"damage": 14.2, "windup": 0.16, "active": 0.22, "recovery": 0.30,
				"kb_horiz": 22.0, "kb_vert": 7.2, "hitstun": 1.05, "radius": 3.9,
				"mp_cost": mp_c, "gains_mp": false, "breaks_guard": true, "causes_knockdown": true,
				"otg_capable": true, "hyper_armor": true, "is_ultimate": true, "hitstop_bonus": 0.03,
				"spawns_projectile": false, "fx_color": col, "motion_style": "heavy_quake_burst", "vfx_element": "martial_impact",
			}
		"zxc_tempest_burst":
			return {
				"id": "z_mp_tempest", "label": lbl + "!!", "special_mode": "mypage_zxc_tempest_burst",
				"damage": 12.8, "hits": 3, "windup": 0.14, "active": 0.34, "recovery": 0.28,
				"kb_horiz": 16.0, "kb_vert": 6.0, "hitstun": 0.96, "radius": 3.4,
				"mp_cost": mp_c, "gains_mp": false, "breaks_guard": true, "causes_knockdown": true,
				"hyper_armor": true, "is_ultimate": true, "hitstop_bonus": 0.025,
				"spawns_projectile": false, "fx_color": col, "motion_style": "mixamo_hurricane_kick", "vfx_element": "martial_impact",
			}
		"zxc_aegis_breaker":
			return {
				"id": "z_mp_aegis", "label": lbl + "!!", "special_mode": "mypage_zxc_aegis_breaker",
				"damage": 13.6, "windup": 0.15, "active": 0.22, "recovery": 0.28,
				"kb_horiz": 17.5, "kb_vert": 5.4, "hitstun": 1.02, "radius": 3.3,
				"mp_cost": mp_c, "gains_mp": false, "breaks_guard": true, "causes_knockdown": true,
				"otg_capable": true, "hyper_armor": true, "is_ultimate": true, "hitstop_bonus": 0.03,
				"spawns_projectile": false, "fx_color": col, "motion_style": "heavy_two_hand_overhead", "vfx_element": "martial_impact",
			}
	return {}

func _prepare_ultimate_presentation(title: String, accent_col: Color) -> void:
	_active_move["hyper_armor"] = true
	_active_move["is_ultimate"] = true
	_ultimate_chase_target = null
	_ultimate_surge_active = false
	var near_ult := _find_nearest_enemy(5.2)
	if is_instance_valid(near_ult) and not near_ult.is_dead_or_respawning:
		_ultimate_chase_target = near_ult
		var to_u := near_ult.global_position - global_position
		to_u.y = 0.0
		if to_u.length_squared() > 0.002:
			facing_dir = to_u.normalized()
			_update_visual_facing()
		_ultimate_surge_active = (to_u.length() > 1.10)
	VfxHelper.spawn_shockwave_ring_exact(vfx_parent, global_position + Vector3(0.0, 0.20, 0.0), accent_col, 2.35, 0.26)
	VfxHelper.spawn_burst(vfx_parent, global_position + Vector3(0.0, 1.05, 0.0), accent_col, 0.34, 1.65, 0.22)
	SfxHelper.play(vfx_parent, "special", -3.8, 0.86)
	if camera_rig:
		if camera_rig.has_method("trigger_ultimate_startup"):
			camera_rig.trigger_ultimate_startup(global_position + Vector3(0.0, 1.0, 0.0), accent_col)
		else:
			camera_rig.kick_fov(-6.0, 0.28)
			camera_rig.set_dramatic_focus(global_position + Vector3(0.0, 1.0, 0.0), 0.52, 0.32)
	var clean_title := title.strip_edges()
	if clean_title == "":
		clean_title = str(_active_move.get("label", "필살기 발동!!"))
	ultimate_triggered.emit(self, clean_title, accent_col, _special_mode)

func try_ultimate_special() -> void:
	if active_emote_id != "" and not active_emote_is_victory:
		cancel_emote()
	if is_dead_or_respawning:
		return
	# [E] / [Q] 1-key Ultimate ALWAYS fires the true Ultimate Special (a_x) — NEVER downgrades to dash/air specials!
	if state != State.ATTACK:
		velocity.x *= 0.25
		velocity.z *= 0.25
		if not is_on_floor():
			velocity.y = minf(velocity.y, -4.5 if global_position.y >= 1.65 else 0.0)
	try_special_skill(true, "a_x")

func try_special_skill(force_ultimate: bool = false, forced_slot: String = "") -> void:
	if active_emote_id != "" and not active_emote_is_victory:
		cancel_emote()
	if is_dead_or_respawning:
		return
	var aiming_now := force_ultimate or (forced_slot == "a_x") or (state == State.AIMING) or _is_aiming()
	var is_air := false if (force_ultimate or forced_slot in ["a_x", "d_x"]) else ((forced_slot == "j_x") or _is_airborne_now() or _recent_jump_timer > 0.0 or velocity.y > 1.5)
	if is_air and _air_special_used:
		return
	var dash_held_now := (forced_slot == "d_x") or (not force_ultimate and forced_slot != "a_x" and _is_dash_held())
	var cancel_dash_atk := (not force_ultimate and forced_slot != "a_x") and ((forced_slot == "d_x") or (state == State.ATTACK and (_special_mode == "dash_attack" or dash_held_now) and not aiming_now and not is_air))
	var pre_was_dashing := (forced_slot == "d_x") or ((state in [State.DASH, State.BRAKE] or cancel_dash_atk or dash_held_now) and not is_air and not aiming_now)
	var intended_slot := forced_slot if forced_slot != "" else ("j_x" if is_air else ("d_x" if pre_was_dashing else ("a_x" if (aiming_now or body_morph_id != "") else "")))
	var cost := _get_special_cost(intended_slot == "d_x", intended_slot == "j_x")
	if state == State.ATTACK:
		if not _has_enough_mp(cost):
			_notify_insufficient_mp(cost)
			return
		if _is_cancelable_for_special(true):
			if _can_special_cancel_now(true):
				var hit_just := _is_just_frame_window_open()
				_combo_cancel_chain = true
				_buffered_input = ""
				_buffered_special_slot = ""
				_buffer_timer = 0.0
				_buffered_just_frame = false
				_bounce_hit_landed_elapsed = -1.0
				_active_move = {}
				_special_mode = ""
				if hit_just:
					_trigger_just_frame_cancel()
				else:
					_just_frame_hit_elapsed = -1.0
				_trigger_cancel_flash()
				if intended_slot == "a_x" or aiming_now:
					state = State.AIMING
				elif intended_slot == "d_x" or cancel_dash_atk:
					state = State.DASH
				else:
					state = State.IDLE
			else:
				# 0.55s buffer survives Heavy's 0.36~0.42s C1/X1/X2 windup AND preserves intended_slot even if Z is released!
				_buffered_input = "ultimate" if intended_slot == "a_x" else "special"
				_buffered_special_slot = intended_slot
				_buffer_timer = 0.55
				_buffered_just_frame = _is_just_frame_window_open()
				return
		else:
			return
	if not (state in [State.IDLE, State.MOVE, State.AIMING, State.DASH, State.BRAKE, State.GUARD, State.CHASE_DASH]):
		return
	if state == State.CHASE_DASH:
		_is_manual_v_air_chase = false
		_chase_target = null
	var was_aiming := (intended_slot == "a_x") or (state == State.AIMING) or _is_aiming()
	var was_dashing := (intended_slot == "d_x") or ((state in [State.DASH, State.BRAKE] or dash_held_now) and (not is_air) and not was_aiming)
	cost = _get_special_cost(was_dashing, is_air)
	if not _consume_mp(cost):
		_trigger_mp_misfire(cost)
		return
	if is_air:
		_air_special_used = true
		_air_weak_used = true
		_air_strong_used = true
		_recent_jump_timer = 0.0
	if was_aiming:
		var ap := get_aim_point(5.5)
		var to_ap := ap - global_position
		to_ap.y = 0.0
		if to_ap.length_squared() > 0.01:
			facing_dir = to_ap.normalized()
			_update_visual_facing()
	SfxHelper.play(vfx_parent, "special", -7.0)

	if not is_air and not (was_dashing and not was_aiming):
		var mp_zxc_id := _get_active_mypage_skill_id("skill_zxc")
		if mp_zxc_id != "":
			var mp_zxc_mv := _build_mypage_skill_move("skill_zxc", mp_zxc_id)
			if not mp_zxc_mv.is_empty():
				_special_mode = str(mp_zxc_mv.get("special_mode", ""))
				_active_move = mp_zxc_mv
				_prepare_ultimate_presentation(str(_active_move.get("label", "필살기 발동!!")), _active_move.get("fx_color", Color(1.0, 0.74, 0.16)) as Color)
				_begin_attack_state()
				return
	if body_morph_id != "" and style_cfg.has("specials"):
		var bm_slot := "j_x" if is_air else ("d_x" if (was_dashing and not was_aiming) else "a_x")
		var bm_sp: Dictionary = (style_cfg["specials"] as Dictionary).get(bm_slot, {}) as Dictionary
		if not bm_sp.is_empty():
			_special_mode = str(bm_sp.get("special_mode", ""))
			_active_move = bm_sp.duplicate(true)
			if _special_mode in ["jw_bal_dash_xc_hook", "morph_bal_dxc_extend", "morph_bal_vxc_extend", "morph_heavy_dxc_lockon", "morph_heavy_vxc_slam", "morph_agile_rush"]:
				var lock_r := 2.65 if _special_mode == "morph_heavy_dxc_lockon" else 3.8
				# Front-only lock (same rule as Z aim, 8644464): never spin 180 to an enemy behind.
				# A live Z lock target keeps priority; otherwise pick from the front cone of the current facing.
				var near_hk: FighterBase = null
				if was_aiming and is_instance_valid(_aim_locked_target) and not _aim_locked_target.is_dead_or_respawning and global_position.distance_to(_aim_locked_target.global_position) <= lock_r:
					near_hk = _aim_locked_target
				if near_hk == null:
					near_hk = _find_enemy_in_direction(facing_dir, lock_r, null, true)
				if is_instance_valid(near_hk):
					var to_hk := near_hk.global_position - global_position
					to_hk.y = 0.0
					if to_hk.length_squared() > 0.002:
						facing_dir = to_hk.normalized()
						_update_visual_facing()
				if _special_mode == "jw_bal_dash_xc_hook":
					velocity.x *= 0.15
					velocity.z *= 0.15
			if _special_mode == "jw_agile_air_upper":
				# Align Agile VXC altitude right into the enemy's chin/chest band (enemy.y + 0.15..0.95) instead of overshooting 1.5m above!
				var near_up_s := _find_nearest_enemy(2.8)
				if is_instance_valid(near_up_s) and not near_up_s.is_dead_or_respawning:
					var to_up_s := near_up_s.global_position - global_position
					to_up_s.y = 0.0
					if to_up_s.length_squared() > 0.002:
						facing_dir = to_up_s.normalized()
						_update_visual_facing()
					var target_foot_y := clampf(near_up_s.global_position.y - 0.18, 0.20, near_up_s.global_position.y + 0.25)
					var dy_up := target_foot_y - global_position.y
					velocity.y = clampf(dy_up * 9.0 + 1.2, -3.5, 4.0)
				else:
					velocity.y = clampf(velocity.y, 1.5, 4.2)
			if bm_slot == "a_x":
				var ult_col: Color = Color(0.24, 0.90, 1.0) if _special_mode == "morph_agile_zxc" else (_active_move.get("fx_color", Color(1.0, 0.74, 0.16)) as Color)
				var ult_title := str(_active_move.get("label", "필살기 발동!!"))
				_prepare_ultimate_presentation(ult_title, ult_col)
			_begin_attack_state()
			return

	var slot_key := "j_x" if is_air else ("d_x" if (was_dashing and not was_aiming) else "a_x")
	if is_awakened:
		if _try_prepare_awakened_move(slot_key):
			return

	var mv := _resolve_special_slot_move(slot_key, {"was_aiming": was_aiming, "is_awakened": is_awakened})
	if mv.is_empty():
		return
	_special_mode = str(mv.get("special_mode", ""))
	_active_move = mv
	_begin_attack_state()

func _start_bat_swing() -> void:
	_special_mode = "bat_swing"
	_active_move = {
		"id": "bat_swing",
		"label": "파워 배트 강타",
		"damage": 6.0,
		"windup": 0.14,
		"active": 0.20,
		"recovery": 0.28,
		"kb_horiz": 15.5,
		"kb_vert": 4.2,
		"hitstun": 0.72,
		"radius": 2.5,
		"is_strong_mp": true,
		"gains_mp": true,
		"opens_chase": false,
		"spawns_projectile": false,
		"causes_knockdown": true,
		"fx_color": Color(0.85, 0.58, 0.24),
	}
	_begin_attack_state()

func _start_move(move: Dictionary, kind_tag: String) -> void:
	if move.is_empty():
		_active_move = {}
		_special_mode = ""
		state = State.IDLE
		return
	_active_move = move
	_special_mode = ""
	if kind_tag == "dash_c" or kind_tag == "dash_x":
		_special_mode = "dash_attack"
		VfxHelper.spawn_dust(vfx_parent, global_position, 4)
		SfxHelper.play(vfx_parent, "dash", -8.0, 1.15)
	elif kind_tag == "agile_air_chain":
		_special_mode = "agile_air_chain"
	elif kind_tag == "air_x" and style_id == CharacterStyleData.StyleId.ESPER and str(_active_move.get("motion_style", "")) != "air_dive_kick":
		_special_mode = "esper_air_drop"
	elif kind_tag == "air_x" and (style_id in [CharacterStyleData.StyleId.BRAWLER, CharacterStyleData.StyleId.SPY, CharacterStyleData.StyleId.WIND_SAMURAI, CharacterStyleData.StyleId.AI_ENEMY] or CharacterStyleData.is_flagship_accessory(accessory_id) or str(_active_move.get("motion_style", "")) == "air_dive_kick"):
		_special_mode = "air_dive"
	elif kind_tag == "air_c" and style_id == CharacterStyleData.StyleId.ESPER:
		_special_mode = "esper_air_c"
	elif kind_tag == "air_c" and body_morph_id == "" and style_id == CharacterStyleData.StyleId.BRAWLER and not bool(_active_move.get("spawns_projectile", false)):
		_special_mode = "brawler_air_c"
	_begin_attack_state()

func _begin_attack_state() -> void:
	if _active_move.is_empty():
		_special_mode = ""
		state = State.IDLE
		return
	_apply_micro_soft_lock_on()
	_attack_cast_seq += 1
	_started_attack_on_floor = not _is_airborne_now()
	state = State.ATTACK
	_state_stuck_timer = 0.0
	_last_watched_state = int(State.ATTACK)
	_attack_elapsed = 0.0
	_attack_phase = "windup"
	_is_chain_finisher_attack = bool(_active_move.get("chain_finisher", false))
	_attack_hit_done = false
	_attack_self_lift_done = false
	_attack_landed_this_move = false
	_mp_gained_this_move = false
	_awk_gained_this_move = false
	_has_locked_aim_point = false
	_multi_hit_stage = 0
	_buffered_input = ""
	_buffered_special_slot = ""
	_buffer_timer = 0.0
	_buffered_just_frame = false
	_queued_extra_c = false
	_queued_x_after_c = false
	_just_frame_hit_elapsed = -1.0
	_bounce_hit_landed_elapsed = -1.0
	_just_frame_hit_bonus_consumed = false
	_bounce_magnet_target = null
	var mv_id_pre := str(_active_move.get("id", ""))
	if _started_attack_on_floor and body_morph_id != "" and mv_id_pre in ["c1", "c2", "c3", "x1", "x2", "d_c"]:
		var b_foe := _find_nearby_bounced_enemy(3.8)
		if is_instance_valid(b_foe):
			_bounce_magnet_target = b_foe
			var to_bf := b_foe.global_position - global_position
			to_bf.y = 0.0
			if to_bf.length_squared() > 0.002:
				facing_dir = to_bf.normalized()
				_update_visual_facing()
	guard_shield.visible = false
	var jf_empowered := _just_frame_armed
	_just_frame_armed = false
	if jf_empowered:
		_just_frame_cancel_grace = 0.0
		_active_move = _active_move.duplicate(true)
		_active_move["_just_frame_empowered"] = true
		_active_move["windup"] = clampf(float(_active_move.get("windup", 0.10)) * JUST_FRAME_WINDUP_MULT, 0.035, 0.25)
	_ensure_move_motion_sync(_active_move, _special_mode)
	var mv_id := str(_active_move.get("id", ""))
	var is_awk_skill := bool(_active_move.get("awakened_skill", false))
	if is_awk_skill:
		_active_move = _active_move.duplicate(true)
		if _combo_cancel_chain:
			_combo_cancel_chain = false
			var prof := CharacterStyleData.get_combo_tuning_profile(accessory_id)
			var w_mult := float(prof.get("special_cancel_windup_mult", 0.72))
			_active_move["windup"] = clampf(float(_active_move.get("windup", 0.10)) * w_mult, 0.045, 0.14)
		var awk_slot := str(_active_move.get("awakened_slot", _active_move.get("slot", "")))
		if awk_slot == "a_x" or bool(_active_move.get("super_armor", false)):
			_active_move["hyper_armor"] = true
			_active_move["breaks_guard"] = true
			_active_move["kb_horiz"] = maxf(float(_active_move.get("kb_horiz", 18.0)), 18.0)
			if _special_mode != "ice_age":
				_active_move["causes_knockdown"] = true
		var awk_lbl := str(_active_move.get("label", ""))
		var has_rig_morph_awk: bool = (sd_rig != null and str(sd_rig.get("_body_morph_id")) != "")
		if body_morph_id != "" or has_rig_morph_awk:
			awk_lbl = _sanitize_rig_morph_callout(awk_lbl, awk_slot, true)
			_active_move["label"] = awk_lbl
		last_awakened_skill_event = {
			"slot": awk_slot,
			"id": mv_id,
			"label": awk_lbl,
			"accessory_id": int(accessory_id),
			"damage": float(_active_move.get("damage", 0.0)),
		}
		awakened_skill_triggered.emit(self, awk_slot, mv_id, awk_lbl)
		if is_instance_valid(vfx_parent):
			var gold_col := Color(1.0, 0.86, 0.22)
			VfxHelper.spawn_floating_text(vfx_parent, global_position + Vector3(0.0, 2.45, 0.0), "⚡ " + awk_lbl, gold_col, 1.35)
			VfxHelper.spawn_shockwave_ring(vfx_parent, global_position + Vector3(0.0, 0.85, 0.0), gold_col, 0.35, 3.4 if awk_slot == "a_x" else 2.6, 0.24)
	elif _has_rig_body_morph() and _active_move.has("label"):
		var raw_lbl := str(_active_move.get("label", ""))
		var clean_lbl := _sanitize_rig_morph_callout(raw_lbl, str(_active_move.get("slot", "")), false)
		if clean_lbl != raw_lbl:
			_active_move = _active_move.duplicate()
			_active_move["label"] = clean_lbl
		if _combo_cancel_chain or mv_id.begins_with("a_b_") or mv_id.begins_with("z_"):
			_active_move = _active_move.duplicate()
			if _combo_cancel_chain:
				_combo_cancel_chain = false
				var prof_rm := CharacterStyleData.get_combo_tuning_profile(accessory_id)
				var w_mult_rm := float(prof_rm.get("special_cancel_windup_mult", 0.72))
				_active_move["windup"] = clampf(float(_active_move.get("windup", 0.12)) * w_mult_rm, 0.045, 0.15)
			if mv_id.begins_with("a_b_"):
				_active_move["windup"] = snappedf(clampf(float(_active_move.get("windup", 0.12)) * 0.72, 0.055, 0.115), 0.005)
				if _special_mode == "aim_flame_storm":
					_active_move["damage"] = 5.1
					_active_move["radius"] = 2.9
				elif _special_mode == "aim_ice_time":
					_active_move["damage"] = 4.5
					_active_move["radius"] = 2.9
					_active_move["hitstun"] = 1.15
				elif _special_mode in ["aim_rasengan", "aim_chidori", "aim_itachi_amaterasu", "aim_pain_shinra", "aim_yasuo_e", "aim_leesin_e", "aim_zed_e", "aim_lux_e"]:
					_active_move["windup"] = minf(float(_active_move.get("windup", 0.09)), 0.088)
					_active_move["damage"] = maxf(float(_active_move.get("damage", 5.8)), 5.8)
			elif mv_id.begins_with("z_"):
				_active_move["windup"] = clampf(float(_active_move.get("windup", 0.12)) * 0.85, 0.06, 0.16)
	elif _combo_cancel_chain or mv_id.begins_with("a_b_") or mv_id.begins_with("z_"):
		_active_move = _active_move.duplicate()
		if _combo_cancel_chain:
			_combo_cancel_chain = false
			var prof := CharacterStyleData.get_combo_tuning_profile(accessory_id)
			var w_mult := float(prof.get("special_cancel_windup_mult", 0.72))
			_active_move["windup"] = clampf(float(_active_move.get("windup", 0.12)) * w_mult, 0.045, 0.15)
		if mv_id.begins_with("a_b_"):
			_active_move["windup"] = snappedf(clampf(float(_active_move.get("windup", 0.12)) * 0.72, 0.055, 0.115), 0.005)
			if _special_mode == "aim_flame_storm":
				_active_move["damage"] = 5.1
				_active_move["radius"] = 2.9
			elif _special_mode == "aim_ice_time":
				_active_move["damage"] = 4.5
				_active_move["radius"] = 2.9
				_active_move["hitstun"] = 1.15
			elif _special_mode in ["aim_rasengan", "aim_chidori", "aim_itachi_amaterasu", "aim_pain_shinra", "aim_yasuo_e", "aim_leesin_e", "aim_zed_e", "aim_lux_e"]:
				_active_move["windup"] = minf(float(_active_move.get("windup", 0.09)), 0.088)
				_active_move["damage"] = maxf(float(_active_move.get("damage", 5.8)), 5.8)
		elif mv_id.begins_with("z_"):
			_active_move["hyper_armor"] = true
			_active_move["breaks_guard"] = true
			_active_move["kb_horiz"] = maxf(float(_active_move.get("kb_horiz", 18.0)), 18.0)
			if _special_mode != "ice_age":
				_active_move["causes_knockdown"] = true
			match _special_mode:
				"ice_age":
					_active_move["damage"] = 16.0
					_active_move["hitstun"] = 1.15
					_active_move["radius"] = 4.0
				"flame_emperor":
					_active_move["damage"] = 16.4
					_active_move["radius"] = 3.9
				"flame_rush", "yasuo_last_breath":
					_active_move["damage"] = 17.2
				"cyber_slash":
					_active_move["damage"] = 17.5
				"rubber_gatling", "magma_meteor_rain", "light_yasakani", "kaido_flaming_dragon", "aim_gravity_smash", "zoro_sanzen_sekai":
					_active_move["damage"] = 18.0
				"lightning_kirin", "law_gamma_knife", "leesin_dragon_kick":
					_active_move["damage"] = 18.2
				"rasenshuriken", "shanks_kamusari", "zed_death_mark":
					_active_move["damage"] = 18.5
				"itachi_susanoo", "pain_chibaku":
					_active_move["damage"] = 18.6
				"lux_final_spark":
					_active_move["damage"] = 18.8
				"naruto_bijuu_beam":
					_active_move["damage"] = 19.6
				_:
					_active_move["damage"] = clampf(float(_active_move.get("damage", 17.5)), 16.0, 20.0)

	var aim_def := 5.5
	match _special_mode:
		"aim_law_shambles", "law_gamma_knife":
			aim_def = 4.8
		"aim_shadow_clone":
			aim_def = 5.0
		"pain_chibaku":
			aim_def = 5.8
		"rasenshuriken", "aim_zed_q":
			aim_def = 6.0
		"aim_leesin_q2":
			aim_def = 6.5
	if _special_mode == "ice_age":
		_locked_aim_point = get_aim_point(3.6) if _aim_was_active else global_position
	else:
		_locked_aim_point = get_aim_point(aim_def)
	if absf(_locked_aim_point.y - global_position.y) <= 1.2:
		_locked_aim_point.y = global_position.y
	_has_locked_aim_point = true

	var tm_chk := _get_move_hitbox_metrics(_active_move, _special_mode)
	var is_remote_aim_aoe := (
		str(tm_chk.get("shape", "")) == "aoe"
		and str(tm_chk.get("center_mode", "")) == "aim"
		and mv_id.begins_with("a_b_")
	)
	if is_remote_aim_aoe:
		# Principle B safety guard: any remaining aim-targeted ground AoE must telegraph >= 0.44s!
		var spd_chk := maxf(float(style_cfg.get("atk_speed_mult", 1.0)) * (1.0 + pve_cdr * 0.45), 0.25)
		var min_raw_w := (0.45 * spd_chk) / ATTACK_TEMPO_SCALE
		_active_move["windup"] = maxf(float(_active_move.get("windup", 0.45)), min_raw_w)

	# LoL Polar-UV Ground Telegraph during windup calibrated 1:1 with _get_move_hitbox_metrics!
	if (
		_special_mode in [
			"flame_emperor", "rasenshuriken", "naruto_bijuu_beam", "lightning_kirin",
			"magma_meteor_rain", "ice_age", "light_yasakani", "aim_flame_storm",
			"aim_zoro_tatsumaki", "aim_gravity_smash", "law_gamma_knife",
			"pain_chibaku", "kaido_flaming_dragon", "kaido_ragnaraku",
			"awk_gravity_blackhole", "awk_gravity_earthshatter", "awk_gravity_meteor_impact",
			"awk_leesin_thunder_resonate", "awk_zed_galaxy_mark"
		]
		or is_remote_aim_aoe
		or (is_awk_skill and str(_active_move.get("shape", "")) == "aoe" and _special_mode != "awk_lux_singularity")
	):
		var tm := tm_chk
		var tele_pos := _locked_aim_point
		if _special_mode == "naruto_bijuu_beam":
			tele_pos = global_position + facing_dir * (float(tm["length"]) * 0.5)
		elif str(tm["center_mode"]) == "front":
			tele_pos = global_position + facing_dir * float(tm["center_offset"])
		elif str(tm["center_mode"]) == "self":
			tele_pos = global_position
		var tele_rad := float(tm["eff_radius"])
		var spd_m: float = maxf(float(style_cfg.get("atk_speed_mult", 1.0)), 0.1)
		var tele_dur: float = maxf(0.16, (float(_active_move.get("windup", 0.16)) * ATTACK_TEMPO_SCALE) / spd_m + 0.08)
		var tele_col: Color = _active_move.get("fx_color", Color(1.0, 0.35, 0.15))
		VfxHelper.spawn_ground_telegraph(vfx_parent, tele_pos, tele_rad, tele_col, tele_dur)
	# Wave 20: Savage Berserker Ground Slam windup leap + unmistakable red-gold floor crater telegraph!
	var sig_ms := str(_active_move.get("motion_style", ""))
	if sig_ms == "savage_ground_slam":
		if is_on_floor():
			velocity.y = maxf(velocity.y, 2.2)
		var sl_rad := maxf(float(_active_move.get("radius", 3.0)), 2.6)
		var sl_spd := maxf(float(style_cfg.get("atk_speed_mult", 1.0)), 0.2)
		var sl_dur := maxf(0.16, (float(_active_move.get("windup", 0.15)) * ATTACK_TEMPO_SCALE) / sl_spd + 0.08)
		var sl_col: Color = _active_move.get("fx_color", Color(1.0, 0.42, 0.10)) as Color
		VfxHelper.spawn_ground_telegraph(vfx_parent, global_position + facing_dir * 1.25, sl_rad, sl_col, sl_dur)
	elif sig_ms == "bounce_axe_slam" and is_on_floor():
		velocity.y = maxf(velocity.y, 2.8)
	var final_timings := _get_attack_timings()
	last_move_startup_f = roundi(final_timings.x * 60.0)
	last_move_recovery_f = roundi(final_timings.z * 60.0)
	_sync_attack_phase_and_gimmick_telemetry()

func _execute_chase_followup() -> void:
	var target := _chase_target
	var c_kind := _chase_kind
	var c_step := _chase_step
	_chase_window_timer = 0.0
	_chase_target = null
	if not is_instance_valid(target) or target.is_dead_or_respawning:
		return

	if style_id == CharacterStyleData.StyleId.ESPER and c_kind == "c":
		var cc: Dictionary = style_cfg.get("c_chase", {})
		if cc.is_empty():
			return
		var to_t := target.global_position - global_position
		to_t.y = 0.0
		if to_t.length_squared() > 0.001:
			facing_dir = to_t.normalized()
		_locked_proj_target = target
		_start_move(cc, "c_chase")
		return

	state = State.CHASE_DASH
	_chase_elapsed = 0.0
	_chase_afterimage_timer = 0.0
	_chase_target = target
	_chase_kind = c_kind
	_chase_step = maxi(0, c_step)
	_combo_reset_timer = 0.0
	SfxHelper.play(vfx_parent, "dash", -7.0, 1.3)

func _process_chase_dash(delta: float) -> void:
	_chase_elapsed += delta
	_chase_afterimage_timer -= delta

	var max_chase_t := 0.24 if _is_manual_v_air_chase else 0.45
	if not is_instance_valid(_chase_target) or _chase_target.is_dead_or_respawning or _chase_elapsed > max_chase_t:
		var was_manual := _is_manual_v_air_chase
		var last_t := _chase_target
		_chase_target = null
		_is_manual_v_air_chase = false
		if was_manual:
			global_position.y = clampf(global_position.y, 0.75, 2.05)
			var sync_vy := clampf(last_t.velocity.y + 1.2, 2.2, 4.6) if is_instance_valid(last_t) else 3.0
			velocity = Vector3(0.0, sync_vy, 0.0)
			knockback_vel = Vector3.ZERO
			state = State.MOVE
			if _buffered_input in ["c", "x"]:
				_dispatch_buffered_input(false)
		else:
			state = State.IDLE
		return

	var target_pos := _chase_target.global_position
	var away_dir := global_position - target_pos
	var flat_away := Vector3(away_dir.x, 0.0, away_dir.z)
	if flat_away.length_squared() < 0.001:
		flat_away = -facing_dir
	flat_away = flat_away.normalized()

	var dest_y := clampf(target_pos.y - 0.08, 0.85, 2.05) if _is_manual_v_air_chase else target_pos.y
	var dest := Vector3(target_pos.x, dest_y, target_pos.z) + flat_away * CHASE_STOP_DIST
	var to_dest := dest - global_position
	var dist_to_dest := to_dest.length()
	var chase_spd: float = 30.0 if _is_manual_v_air_chase else maxf(10.0, float(style_cfg.get("chase_speed", 24.0)))

	var to_enemy := target_pos - global_position
	to_enemy.y = 0.0
	if to_enemy.length_squared() > 0.001:
		facing_dir = to_enemy.normalized()
		_update_visual_facing()

	if _chase_afterimage_timer <= 0.0:
		_chase_afterimage_timer = 0.035
		var yaw := atan2(facing_dir.x, facing_dir.z)
		VfxHelper.spawn_afterimage(vfx_parent, global_position + Vector3(0.0, float(style_cfg.get("capsule_height", 1.75)) * 0.5, 0.0), float(style_cfg.get("capsule_radius", 0.4)), float(style_cfg.get("capsule_height", 1.75)), style_cfg.get("color", Color.WHITE), yaw, 0.55)

	var arrive_eps := 0.42 if _is_manual_v_air_chase else 0.55
	var arrive_t := 0.22 if _is_manual_v_air_chase else 0.40
	if dist_to_dest <= arrive_eps or _chase_elapsed >= arrive_t:
		var arrived_target := _chase_target
		var was_manual_v := _is_manual_v_air_chase
		_chase_target = null
		_is_manual_v_air_chase = false
		knockback_vel = Vector3.ZERO
		if was_manual_v:
			# Snap cleanly into combat distance in front of target nose & match vertical rhythm (zero overshoot!)
			if is_instance_valid(arrived_target) and not arrived_target.is_dead_or_respawning:
				var tp := arrived_target.global_position
				var flat_off := Vector3(global_position.x - tp.x, 0.0, global_position.z - tp.z)
				if flat_off.length() > 1.05:
					var d_off := flat_off.normalized()
					global_position.x = tp.x + d_off.x * CHASE_STOP_DIST
					global_position.z = tp.z + d_off.z * CHASE_STOP_DIST
				global_position.y = clampf(tp.y - 0.06, 0.85, 2.05)
				var synced_vy := clampf(arrived_target.velocity.y + 1.2, 2.4, 4.8)
				velocity = Vector3(0.0, synced_vy, 0.0)
			else:
				velocity = Vector3(0.0, 2.6, 0.0)
			state = State.MOVE
			if _buffered_input in ["c", "x"]:
				_dispatch_buffered_input(false)
			return
		velocity = Vector3(0.0, 2.2 if not is_on_floor() else 0.0, 0.0)
		if _chase_kind == "c":
			var cc: Dictionary = style_cfg.get("c_chase", {})
			if cc.is_empty():
				state = State.IDLE
			else:
				_start_move(cc, "c_chase")
		else:
			var raw_xc: Variant = style_cfg.get("x_chase", [])
			var x_chases: Array = raw_xc if raw_xc is Array else ([raw_xc] if raw_xc is Dictionary else [])
			if _chase_step >= 0 and _chase_step < x_chases.size():
				var mv: Dictionary = x_chases[_chase_step]
				_chase_step += 1
				_start_move(mv, "x_chase")
			else:
				state = State.IDLE
		return

	velocity = (to_dest / maxf(dist_to_dest, 0.001)) * chase_spd
	move_and_slide()

func _process_attack(delta: float) -> void:
	if _active_move.is_empty():
		_force_recover_to_idle("empty_active_move")
		return
	var timings := _get_attack_timings()
	var windup: float = timings.x
	var active: float = timings.y
	var recovery: float = timings.z

	_attack_elapsed += delta
	if _attack_elapsed >= 2.4 or (windup + active + recovery) <= 0.01:
		_force_recover_to_idle("attack_watchdog")
		return

	# Movement during special attack types
	if _special_mode == "flame_rush":
		if _attack_elapsed >= windup and _attack_elapsed < windup + active:
			var rush_spd := 9.5
			if is_instance_valid(opponent) and not opponent.is_dead_or_respawning:
				var to_opp := opponent.global_position - global_position
				to_opp.y = 0.0
				if to_opp.length() < 1.35 and to_opp.length_squared() > 0.0001 and facing_dir.dot(to_opp.normalized()) > 0.2:
					rush_spd = 3.6
			velocity.x = facing_dir.x * rush_spd
			velocity.z = facing_dir.z * rush_spd
		else:
			velocity.x = knockback_vel.x
			velocity.z = knockback_vel.z
	elif _special_mode == "aim_leesin_q":
		velocity.x = move_toward(velocity.x, knockback_vel.x, 45.0 * delta)
		velocity.z = move_toward(velocity.z, knockback_vel.z, 45.0 * delta)
	elif _special_mode == "aim_leesin_q2":
		if _attack_elapsed >= windup and _attack_elapsed < windup + active:
			if is_instance_valid(sonic_mark_target) and not sonic_mark_target.is_dead_or_respawning:
				var to_m := (sonic_mark_target.global_position + Vector3(0.0, 0.25, 0.0)) - global_position
				var flat_m := Vector3(to_m.x, 0.0, to_m.z)
				if flat_m.length_squared() > 0.002:
					facing_dir = flat_m.normalized()
					_update_visual_facing()
				var dir3 := to_m.normalized() if to_m.length_squared() > 0.01 else facing_dir
				velocity.x = dir3.x * 24.0
				velocity.z = dir3.z * 24.0
				if absf(to_m.y) > 0.25:
					velocity.y = clampf(dir3.y * 18.0, -14.0, 14.0)
			else:
				velocity.x = facing_dir.x * 21.0
				velocity.z = facing_dir.z * 21.0
		else:
			velocity.x = move_toward(velocity.x, knockback_vel.x, GROUND_STOP_DECEL * delta)
			velocity.z = move_toward(velocity.z, knockback_vel.z, GROUND_STOP_DECEL * delta)
	elif (
		_special_mode in [
			"cyber_phantom", "aim_chidori", "zoro_sanzen_sekai", "aim_rasengan",
			"aim_ice_time", "aim_light_sword", "aim_law_radio", "shanks_kamusari",
			"aim_yasuo_e",
			"naruto_twin_rasen", "kaido_ragnaraku", "kaido_flaming_dragon",
			"itachi_crow_dash", "pain_asura_rush", "zed_shadow_dash", "lux_prism_dash",
			"leesin_iron_rush", "luffy_jet_rifle", "sasuke_lightning_dash",
			"magma_hound_dash", "ice_capsule_dash", "light_kick_beam",
			"law_takt_surge", "shanks_charge", "yasuo_gale_dash", "zoro_asura_dash",
			"awk_cyber_overdrive_dash", "awk_cyber_dimension", "awk_yasuo_gale_twin",
			"awk_yasuo_hellfire_dash", "awk_leesin_dragon_rush", "awk_zed_nebula_dash",
			"awk_lux_prism_rush"
		]
		or (bool(_active_move.get("awakened_skill", false)) and _special_mode != "awk_gravity_vortex_spin" and (float(_active_move.get("dash_speed", 0.0)) > 1.0 or bool(_active_move.get("passthrough", false)) or (str(_active_move.get("awakened_slot", "")) == "d_x" and str(_active_move.get("shape", "")) != "aoe") or float(_active_move.get("step_in_impulse", 0.0)) >= 14.0))
	):
		if _attack_elapsed >= windup and _attack_elapsed < windup + active and not (_special_mode == "aim_law_radio" and (_attack_hit_done or _multi_hit_stage > 0)):
			var rush_v := float(_active_move.get("dash_speed", 0.0))
			if rush_v <= 0.1:
				rush_v = 19.0
				if _special_mode in ["shanks_kamusari", "light_kick_beam", "sasuke_lightning_dash", "awk_cyber_dimension", "awk_cyber_overdrive_dash"]:
					rush_v = 24.0
				elif _special_mode in ["zoro_sanzen_sekai", "zoro_asura_dash", "zed_shadow_dash", "shanks_charge", "luffy_jet_rifle", "awk_yasuo_gale_twin", "awk_yasuo_hellfire_dash", "awk_leesin_dragon_rush", "awk_zed_nebula_dash", "awk_lux_prism_rush"]:
					rush_v = 22.0
				elif _special_mode in ["law_takt_surge", "kaido_ragnaraku"]:
					rush_v = 20.0
				elif _special_mode in ["aim_chidori", "aim_light_sword", "aim_yasuo_e", "aim_law_radio", "aim_rasengan", "aim_ice_time"]:
					rush_v = 18.0
				elif _special_mode == "kaido_flaming_dragon":
					rush_v = 14.5
				elif bool(_active_move.get("awakened_skill", false)):
					rush_v = clampf(float(_active_move.get("step_in_impulse", 21.0)), 14.0, 25.0)
			velocity.x = facing_dir.x * rush_v
			velocity.z = facing_dir.z * rush_v
		else:
			velocity.x = move_toward(velocity.x, knockback_vel.x, GROUND_STOP_DECEL * delta)
			velocity.z = move_toward(velocity.z, knockback_vel.z, GROUND_STOP_DECEL * delta)
	elif _special_mode in ["yasuo_last_breath", "awk_yasuo_nightbringer_r"]:
		velocity.x = move_toward(velocity.x, 0.0, GROUND_STOP_DECEL * delta)
		velocity.z = move_toward(velocity.z, 0.0, GROUND_STOP_DECEL * delta)
	elif (
		_special_mode in [
			"flame_meteor", "sasuke_chidori_dive", "zoro_tiger_hunt", "luffy_gigant_axe",
			"naruto_oodama_drop", "kaido_dragon_twister", "magma_crimson_drop",
			"ice_glacier_drop", "law_takt_air", "shanks_divine_dive",
			"itachi_crow_storm", "pain_almighty_drop", "yasuo_airblade",
			"leesin_resonating_drop", "zed_shadow_drop", "lux_prismatic_drop",
			"gravity_meteor_slam",
			"awk_gravity_nebula_drop", "awk_yasuo_sky_rend", "awk_leesin_thunder_drop",
			"awk_zed_cosmic_drop", "awk_lux_starlight_drop"
		]
		or (bool(_active_move.get("awakened_skill", false)) and str(_active_move.get("awakened_slot", "")) == "j_x" and not bool(_active_move.get("spawns_projectile", false)) and float(_active_move.get("step_in_impulse", 1.0)) > 0.5 and str(_active_move.get("motion_style", "air_dive_kick")) in ["air_dive_kick", "overhead_slam"])
	):
		if _attack_elapsed >= windup:
			velocity.x = facing_dir.x * 4.2
			velocity.z = facing_dir.z * 4.2
			velocity.y = -21.0
	elif bool(_active_move.get("awakened_skill", false)) and str(_active_move.get("awakened_slot", "")) == "j_x":
		velocity.x = move_toward(velocity.x, knockback_vel.x, GROUND_STOP_DECEL * 0.35 * delta)
		velocity.z = move_toward(velocity.z, knockback_vel.z, GROUND_STOP_DECEL * 0.35 * delta)
	elif _special_mode in ["morph_bal_vxc_extend", "morph_heavy_vxc_slam"]:
		if _attack_elapsed >= windup:
			# Front cone only (same rule as Z aim): the per-frame dive re-lock never turns you to an enemy behind.
			var lock_vxc := _find_enemy_in_direction(facing_dir, 3.4, null, true)
			var dive_fwd := 4.4
			if is_instance_valid(lock_vxc):
				var to_vxc := lock_vxc.global_position - global_position
				to_vxc.y = 0.0
				var vxc_d := to_vxc.length()
				if vxc_d > 0.05:
					facing_dir = to_vxc / vxc_d
					_update_visual_facing()
				dive_fwd = clampf((vxc_d - 0.75) * 6.0, 0.0, 6.2)
			else:
				# A foe practically under your feet (any side) still gets the old straight drop (dive_fwd 0), without turning.
				var under_vxc := _find_nearest_enemy(3.4)
				if is_instance_valid(under_vxc) and Vector2(under_vxc.global_position.x - global_position.x, under_vxc.global_position.z - global_position.z).length() <= 0.75:
					dive_fwd = 0.0
			velocity.x = facing_dir.x * dive_fwd
			velocity.z = facing_dir.z * dive_fwd
			velocity.y = -18.5
	elif _special_mode in ["morph_bal_duck_hook", "morph_bal_dxc_extend", "morph_heavy_dxc_lockon", "morph_agile_rush"] and _active_move.has("dash_lunge_dist"):
		# Authentic 3D fighter lunge: Plant (0~55% windup) -> Crisp Thrust (55% windup..55% active) -> Hard Ground Brake!
		var sp_plant_end := windup * 0.55
		var sp_thrust_end := windup + active * 0.55
		if _attack_elapsed < sp_plant_end:
			var plant_v := facing_dir * 1.15 + knockback_vel
			velocity.x = move_toward(velocity.x, plant_v.x, DASH_ATTACK_BRAKE_DECEL * delta)
			velocity.z = move_toward(velocity.z, plant_v.z, DASH_ATTACK_BRAKE_DECEL * delta)
		elif _attack_elapsed < sp_thrust_end and not _attack_landed_this_move:
			var sp_thrust_dur := maxf(sp_thrust_end - sp_plant_end, 0.06)
			var sp_target_d := maxf(0.40, float(_active_move.get("dash_lunge_dist", 2.00)) - 1.15 * sp_plant_end)
			var sp_a := DASH_ATTACK_BRAKE_DECEL
			var sp_burst := maxf(3.0, -sp_a * sp_thrust_dur + sqrt(sp_a * sp_a * sp_thrust_dur * sp_thrust_dur + 2.0 * sp_a * sp_target_d))
			var sp_foe := _find_nearest_enemy(3.6)
			if is_instance_valid(sp_foe):
				var to_sp := sp_foe.global_position - global_position
				to_sp.y = 0.0
				var sp_d := to_sp.length()
				if sp_d < 1.15 and sp_d > 0.01 and facing_dir.dot(to_sp / sp_d) > 0.35:
					sp_burst = minf(sp_burst, maxf(0.0, (sp_d - 0.82) / maxf(active * 0.55, 0.04)))
			velocity.x = facing_dir.x * sp_burst + knockback_vel.x
			velocity.z = facing_dir.z * sp_burst + knockback_vel.z
		else:
			velocity.x = move_toward(velocity.x, knockback_vel.x, DASH_ATTACK_BRAKE_DECEL * delta)
			velocity.z = move_toward(velocity.z, knockback_vel.z, DASH_ATTACK_BRAKE_DECEL * delta)
			if _attack_elapsed >= windup + active and Vector2(velocity.x - knockback_vel.x, velocity.z - knockback_vel.z).length() <= 2.4:
				velocity.x = knockback_vel.x
				velocity.z = knockback_vel.z
	elif _special_mode == "dash_attack":
		# Phase 6 Anti-Ice-Skating Dash Attack Kinematics:
		# 1) Windup 0~55%: Plant & load weight (<=1.2 m/s micro-step, kill dash slide!)
		# 2) Windup 55% ~ Active 55%: Explosive limb-extension thrust (1.7~2.3m total travel)
		# 3) Active 55%+ / On Hit / Recovery: 140 m/s^2 hard planted-foot brake (<=0.08m recovery slide!)
		var has_lunge_target := _active_move.has("dash_lunge_dist")
		var plant_end := windup * 0.55
		var thrust_end := (windup + active * 0.55) if has_lunge_target else (windup + active * 0.65)
		if _attack_elapsed < plant_end:
			var plant_vx := facing_dir.x * 1.15 + knockback_vel.x
			var plant_vz := facing_dir.z * 1.15 + knockback_vel.z
			velocity.x = move_toward(velocity.x, plant_vx, DASH_ATTACK_BRAKE_DECEL * 1.8 * delta)
			velocity.z = move_toward(velocity.z, plant_vz, DASH_ATTACK_BRAKE_DECEL * 1.8 * delta)
		elif _attack_elapsed < thrust_end and not _attack_landed_this_move:
			var burst := 0.0
			if has_lunge_target:
				var thrust_dur := maxf(thrust_end - plant_end, 0.06)
				var target_d := maxf(0.40, float(_active_move.get("dash_lunge_dist", 2.00)) - 1.15 * plant_end)
				var a_dec := DASH_ATTACK_BRAKE_DECEL
				burst = maxf(3.0, -a_dec * thrust_dur + sqrt(a_dec * a_dec * thrust_dur * thrust_dur + 2.0 * a_dec * target_d))
			else:
				var custom_dash := float(_active_move.get("step_in_impulse", -1.0))
				burst = (custom_dash if custom_dash >= 0.0 else 10.5) if str(_active_move.get("id", "")) == "d_x" else (custom_dash if custom_dash >= 0.0 else 8.8)
			var close_dc: FighterBase = opponent if (is_instance_valid(opponent) and not opponent.is_dead_or_respawning) else _find_nearest_enemy(2.0)
			if is_instance_valid(close_dc) and not close_dc.is_dead_or_respawning:
				var to_dc := close_dc.global_position - global_position
				to_dc.y = 0.0
				var dc_dist := to_dc.length()
				if dc_dist < 1.10 and dc_dist > 0.01 and facing_dir.dot(to_dc / dc_dist) > 0.35:
					burst = minf(burst, maxf(0.0, (dc_dist - 0.80) / maxf(active * 0.55, 0.04)))
			velocity.x = facing_dir.x * burst + knockback_vel.x
			velocity.z = facing_dir.z * burst + knockback_vel.z
		else:
			velocity.x = move_toward(velocity.x, knockback_vel.x, DASH_ATTACK_BRAKE_DECEL * delta)
			velocity.z = move_toward(velocity.z, knockback_vel.z, DASH_ATTACK_BRAKE_DECEL * delta)
			if _attack_elapsed >= windup + active and Vector2(velocity.x - knockback_vel.x, velocity.z - knockback_vel.z).length() <= 2.4:
				velocity.x = knockback_vel.x
				velocity.z = knockback_vel.z
	elif _special_mode == "air_dive":
		if _attack_elapsed >= windup:
			var horiz_dive := 3.2 if body_morph_id != "" else (9.8 if style_id == CharacterStyleData.StyleId.SPY else 3.0)
			velocity.x = facing_dir.x * horiz_dive
			velocity.z = facing_dir.z * horiz_dive
			velocity.y = -17.5
	elif _special_mode == "charge_break":
		if _attack_phase == "active":
			velocity.x = facing_dir.x * 6.5 + knockback_vel.x
			velocity.z = facing_dir.z * 6.5 + knockback_vel.z
		else:
			velocity.x = knockback_vel.x
			velocity.z = knockback_vel.z
	else:
		# Real GetAmped Step-in Lunge combat movement (calm 0.72x impulse!)
		var move_id: String = str(_active_move.get("id", ""))
		if _attack_elapsed < windup:
			if _is_active_ultimate_move() and is_instance_valid(_ultimate_chase_target) and not _ultimate_chase_target.is_dead_or_respawning:
				var to_ult := _ultimate_chase_target.global_position - global_position
				to_ult.y = 0.0
				var ult_dist := to_ult.length()
				if ult_dist > 0.02:
					facing_dir = to_ult / ult_dist
					_update_visual_facing()
				if ult_dist > 1.05:
					var rem_w := maxf(windup - _attack_elapsed, 0.05)
					var surge_spd := clampf((ult_dist - 0.95) / rem_w, 4.5, 19.0)
					velocity.x = facing_dir.x * surge_spd + knockback_vel.x
					velocity.z = facing_dir.z * surge_spd + knockback_vel.z
				else:
					velocity.x = knockback_vel.x
					velocity.z = knockback_vel.z
			elif is_instance_valid(_bounce_magnet_target) and not _bounce_magnet_target.is_dead_or_respawning:
				var to_bm := _bounce_magnet_target.global_position - global_position
				to_bm.y = 0.0
				var bm_dist := to_bm.length()
				if bm_dist > 0.88:
					facing_dir = to_bm / bm_dist
					var mag_spd := clampf(minf(0.85, bm_dist - 0.82) / maxf(windup, 0.06), 0.0, 9.5)
					velocity.x = facing_dir.x * mag_spd + knockback_vel.x
					velocity.z = facing_dir.z * mag_spd + knockback_vel.z
				else:
					velocity.x = knockback_vel.x
					velocity.z = knockback_vel.z
			else:
				var back_spd := 0.0 if (body_morph_id == BODY_MORPH.BODY_HEAVY or _is_active_ultimate_move()) else ((1.0 / BODY_MORPH_TEMPO_SCALE) if body_morph_id != "" else 1.0)
				velocity.x = -facing_dir.x * back_spd + knockback_vel.x
				velocity.z = -facing_dir.z * back_spd + knockback_vel.z
		elif _attack_elapsed < windup + active * 0.68:
			if _is_active_ultimate_move() and is_instance_valid(_ultimate_chase_target) and not _ultimate_chase_target.is_dead_or_respawning:
				var to_ua := _ultimate_chase_target.global_position - global_position
				to_ua.y = 0.0
				var ua_dist := to_ua.length()
				if ua_dist > 0.02:
					facing_dir = to_ua / ua_dist
					_update_visual_facing()
				var ult_track_spd := clampf((ua_dist - 0.90) * 6.5, 0.0, 11.5) if ua_dist > 1.05 else 0.0
				velocity.x = facing_dir.x * ult_track_spd + knockback_vel.x
				velocity.z = facing_dir.z * ult_track_spd + knockback_vel.z
			else:
				var def_lunge := 6.6 if (move_id in ["c3", "c4", "c5", "x1", "x2", "c_chase", "x_chase"]) else 4.9
				var lunge_spd := float(_active_move.get("lunge_speed", -1.0))
				if lunge_spd < 0.0:
					lunge_spd = float(_active_move.get("step_in_impulse", -1.0))
				if lunge_spd < 0.0:
					lunge_spd = def_lunge
				var close_t: FighterBase = _find_nearest_enemy(2.4)
				if is_instance_valid(close_t) and not close_t.is_dead_or_respawning:
					var to_t := close_t.global_position - global_position
					to_t.y = 0.0
					var dist := to_t.length()
					var m_style := str(_active_move.get("motion_style", ""))
					var base_sep := _get_body_personal_radius() + close_t._get_body_personal_radius()
					var stop_d := base_sep + 0.06
					if m_style == "knee_strike":
						stop_d = maxf(0.86, base_sep + 0.12)
					elif m_style == "low_sweep_kick":
						stop_d = base_sep + 0.24
					elif m_style in ["jab_left", "cross_right", "body_hook_left"]:
						stop_d = base_sep + 0.12
					elif m_style == "savage_ground_slam":
						stop_d = base_sep + 0.16
					if dist < stop_d + 0.45 and dist > 0.01 and facing_dir.dot(to_t / dist) > 0.25:
						var max_step := maxf(0.0, dist - stop_d)
						var close_cap := 3.6 if m_style == "knee_strike" else 1.8
						lunge_spd = minf(lunge_spd, minf(close_cap, max_step / maxf(active * 0.68, 0.04)))
				velocity.x = facing_dir.x * lunge_spd + knockback_vel.x
				velocity.z = facing_dir.z * lunge_spd + knockback_vel.z
		else:
			velocity.x = move_toward(velocity.x, knockback_vel.x, GROUND_STOP_DECEL * delta)
			velocity.z = move_toward(velocity.z, knockback_vel.z, GROUND_STOP_DECEL * delta)

	if _special_mode == "jw_agile_air_upper" and _attack_elapsed < windup + active * 0.65:
		var near_up_m := _find_nearest_enemy(2.8)
		if is_instance_valid(near_up_m) and not near_up_m.is_dead_or_respawning:
			# Steer Agile's fist right through enemy chin/chest (enemy.y + 0.15m ~ 0.95m) — zero 1.5m overhead overshoot!
			var target_foot_y := clampf(near_up_m.global_position.y - 0.15, 0.20, near_up_m.global_position.y + 0.22)
			var dy_m := target_foot_y - global_position.y
			velocity.y = clampf(dy_m * 10.5 + 0.8, -4.5, 3.6)
			if global_position.y > near_up_m.global_position.y + 0.25:
				velocity.y = minf(velocity.y, -1.8)
	elif _special_mode == "morph_bal_zx_bounce" and _attack_elapsed < windup and not is_on_floor():
		var near_bz_m := _find_nearest_enemy(3.2)
		if is_instance_valid(near_bz_m) and not near_bz_m.is_dead_or_respawning and near_bz_m.global_position.y > 0.45:
			var to_bzm := near_bz_m.global_position - global_position
			to_bzm.y = 0.0
			var bzm_dist := to_bzm.length()
			if bzm_dist > 0.02:
				facing_dir = to_bzm / bzm_dist
				_update_visual_facing()
			var hop_vx := clampf((bzm_dist - 0.80) * 5.0, 1.8, 6.4)
			velocity.x = facing_dir.x * hop_vx + knockback_vel.x
			velocity.z = facing_dir.z * hop_vx + knockback_vel.z

	move_and_slide()

	# Phase transitions
	if _attack_elapsed < windup:
		_attack_phase = "windup"
		attack_phase_name = "windup"
		attack_phase_progress = clampf(_attack_elapsed / maxf(windup, 0.01), 0.0, 1.0)
	elif _attack_elapsed < windup + active:
		_attack_phase = "active"
		attack_phase_name = "active"
		attack_phase_progress = clampf((_attack_elapsed - windup) / maxf(active, 0.01), 0.0, 1.0)
		if not _attack_self_lift_done:
			_attack_self_lift_done = true
			var lift_vy := float(_active_move.get("self_lift_vy", 0.0))
			if _special_mode == "jw_agile_air_upper":
				var near_up_l := _find_nearest_enemy(2.8)
				if is_instance_valid(near_up_l) and not near_up_l.is_dead_or_respawning:
					var dy_l := (near_up_l.global_position.y - 0.05) - global_position.y
					velocity.y = clampf(dy_l * 8.0 + 1.5, -2.5, 3.2)
				elif lift_vy > 0.0:
					velocity.y = clampf(velocity.y, 1.5, minf(lift_vy, 4.2))
			elif lift_vy > 0.0:
				velocity.y = maxf(velocity.y, lift_vy)
			elif lift_vy < -0.1 and not is_on_floor():
				velocity.y = minf(velocity.y, lift_vy)
			elif str(_active_move.get("motion_style", "")) == "savage_ground_slam" and not is_on_floor():
				velocity.y = minf(velocity.y, -15.5)
		_handle_active_frames(windup, active)
		if _buffered_input != "":
			if _buffered_input in ["special", "ultimate", "aim_c", "aim_x"] and _can_special_cancel_now(_buffered_input in ["special", "ultimate"]):
				_dispatch_buffered_input(true)
				return
			elif _buffered_input in ["c", "x"] and _can_chain_cancel_now(_buffered_input):
				_dispatch_buffered_input(false)
				return
			elif _buffered_input == "jump" and _can_jump_cancel_now():
				_dispatch_buffered_input(false)
				return
	elif _attack_elapsed < windup + active + recovery:
		if _attack_phase == "active" and (_is_passthrough_mode(_special_mode) or bool(_active_move.get("passthrough", false))):
			_passthrough_lock_timer = PASSTHROUGH_LOCK_WINDOW
		_attack_phase = "recovery"
		attack_phase_name = "recovery"
		attack_phase_progress = clampf((_attack_elapsed - windup - active) / maxf(recovery, 0.01), 0.0, 1.0)
		if (_special_mode in ["cyber_rain", "awk_cyber_meteor_rain", "esper_air_c", "brawler_air_c", "agile_air_chain"] or str(_active_move.get("id", "")) == "air_c" or (bool(_active_move.get("awakened_skill", false)) and str(_active_move.get("awakened_slot", "")) == "j_x")) and (_attack_hit_done or body_morph_id != "") and is_on_floor() and velocity.y <= 0.1 and _attack_elapsed >= windup + active + 0.05:
			_attack_phase = ""
			state = State.IDLE
			_sync_attack_phase_and_gimmick_telemetry()
			if _buffered_input != "":
				_dispatch_buffered_input(false)
			return
		if _buffered_input != "":
			if _buffered_input in ["special", "ultimate", "aim_c", "aim_x"] and _can_special_cancel_now(_buffered_input in ["special", "ultimate"]):
				_dispatch_buffered_input(true)
				return
			elif _buffered_input in ["c", "x"] and _can_chain_cancel_now(_buffered_input):
				_dispatch_buffered_input(false)
				return
			elif _buffered_input == "jump" and _can_jump_cancel_now():
				_dispatch_buffered_input(false)
				return
	else:
		if _is_passthrough_mode(_special_mode) or bool(_active_move.get("passthrough", false)):
			_passthrough_lock_timer = PASSTHROUGH_LOCK_WINDOW
		var was_fin := _is_chain_finisher_attack or bool(_active_move.get("chain_finisher", false))
		_is_chain_finisher_attack = false
		if was_fin:
			_queued_extra_c = false
			_queued_x_after_c = false
			if _buffered_input in ["c", "x"]:
				_buffered_input = ""
				_buffer_timer = 0.0
				_buffered_just_frame = false
			_combo_step = 0
			_combo_kind = ""
			_combo_reset_timer = 0.0
		_attack_phase = ""
		_ultimate_chase_target = null
		_ultimate_surge_active = false
		state = State.IDLE
		_sync_attack_phase_and_gimmick_telemetry()
		if _buffered_input != "":
			_dispatch_buffered_input(false)
		else:
			_just_frame_hit_elapsed = -1.0
			_just_frame_armed = false

func _dispatch_buffered_input(is_special_cancel: bool) -> void:
	var next_in := _buffered_input
	var buffered_slot := _buffered_special_slot
	var was_buffered_jf := _buffered_just_frame
	var carry_extra_c := (_queued_extra_c and next_in == "c")
	var carry_x_after_c := (_queued_x_after_c and next_in == "c")
	var was_bounce_cancel_disp := _can_bounce_followup_cancel_now()
	var was_finisher_disp := bool(_active_move.get("chain_finisher", false)) or _is_chain_finisher_attack
	_buffered_input = ""
	_buffered_special_slot = ""
	_buffer_timer = 0.0
	_buffered_just_frame = false
	_queued_extra_c = false
	_queued_x_after_c = false
	_bounce_hit_landed_elapsed = -1.0
	if was_bounce_cancel_disp and next_in in ["c", "x"] and (was_finisher_disp or next_in != _combo_kind):
		_combo_kind = ""
		_combo_step = 0
		_combo_reset_timer = 0.0
	if was_buffered_jf:
		_trigger_just_frame_cancel()
	else:
		_just_frame_hit_elapsed = -1.0
	var keep_dash := (next_in == "special" and (buffered_slot == "d_x" or _special_mode == "dash_attack" or _is_dash_held()) and buffered_slot != "a_x" and not _is_aiming() and not _is_airborne_now())
	if is_special_cancel:
		_combo_cancel_chain = true
		_trigger_cancel_flash()
	if next_in in ["c", "x"] and _started_attack_on_floor and float(_active_move.get("self_lift_vy", 0.0)) <= 0.1 and global_position.y < 0.72:
		# Keep cosmetic slam/step-in hops cleanly grounded when chaining ground C/X combos!
		velocity.y = minf(velocity.y, 0.0)
	if next_in == "ultimate" or buffered_slot == "a_x" or (next_in in ["aim_c", "aim_x", "special"] and _is_aiming()):
		state = State.AIMING
	elif keep_dash:
		state = State.DASH
	else:
		state = State.IDLE
	match next_in:
		"c":
			try_weak_attack()
			if carry_extra_c and state == State.ATTACK and not _is_chain_finisher_attack and not bool(_active_move.get("chain_finisher", false)):
				_buffered_input = "c"
				_buffer_timer = 0.48
			elif carry_x_after_c and state == State.ATTACK and _can_trigger_cx_branch_now():
				# The queued X now sees the C it was meant to follow; it fires at this C's normal chain-cancel point.
				_buffered_input = "x"
				_buffer_timer = maxf(INPUT_BUFFER_GENEROUS, 0.44)
				_buffered_just_frame = false
		"x":
			try_strong_attack()
		"aim_c":
			try_aim_weak()
		"aim_x":
			try_aim_strong()
		"ultimate":
			try_special_skill(true, "a_x")
		"special":
			try_special_skill(buffered_slot == "a_x", buffered_slot)
		"jump":
			try_jump()

func _get_awakened_dmg_scale(normal_ref: float) -> float:
	if not bool(_active_move.get("awakened_skill", false)):
		return 1.0
	return clampf(float(_active_move.get("damage", normal_ref)) / maxf(normal_ref, 0.1), 1.0, 2.6)

func _handle_active_frames(windup: float, active: float) -> void:
	var active_progress := (_attack_elapsed - windup) / maxf(active, 0.01)

	if bool(_active_move.get("awakened_skill", false)) and _execute_awakened_active_frames(windup, active, active_progress):
		return

	if _special_mode == "flame_rush":
		var fr_sc := _get_awakened_dmg_scale(17.2)
		while _multi_hit_stage < 4 and active_progress >= float(_multi_hit_stage) / 4.0:
			var is_finisher := (_multi_hit_stage == 3)
			_multi_hit_stage += 1
			var hit_pos := global_position + Vector3(0.0, 0.9, 0.0) + facing_dir * 1.35
			VfxHelper.spawn_elemental_attack_vfx(vfx_parent, global_position + Vector3(0.0, 0.95, 0.0), facing_dir, "flame", 3.61, 2.26, Color(1.0, 0.35, 0.08), is_finisher, 1.35, 14.0 if is_finisher else -10.0, 0.24)
			VfxHelper.spawn_burst(vfx_parent, hit_pos, Color(1.0, 0.35, 0.08), 0.32, 3.0 if is_finisher else 1.8, 0.22)
			var dmg := (6.4 if is_finisher else 3.6) * fr_sc
			var kbh := 18.5 if is_finisher else 5.2
			var kbv := 6.0 if is_finisher else 1.2
			_perform_melee_check(2.45, dmg, kbh, kbv, 0.72 if is_finisher else 0.34, false, false, Color(1.0, 0.35, 0.08), true if is_finisher else false, is_finisher)
		return

	if _special_mode == "flame_eruption":
		# 3 sequential volcanic pillars erupting along facing_dir with 1:1 2.35m AoE alignment!
		while _multi_hit_stage < 3 and active_progress >= float(_multi_hit_stage) / 3.0:
			var idx := _multi_hit_stage
			_multi_hit_stage += 1
			var p_pos := global_position + facing_dir * (1.6 + float(idx) * 1.85)
			var er_rad := 2.35
			VfxHelper.spawn_flame_pillar(vfx_parent, p_pos, 4.4, er_rad, Color(1.0, 0.36, 0.06), 0.34)
			VfxHelper.spawn_shockwave_ring_exact(vfx_parent, p_pos + Vector3(0.0, 0.15, 0.0), Color(1.0, 0.55, 0.12), er_rad, 0.26)
			SfxHelper.play(vfx_parent, "hit_heavy", -8.0, 0.85 + float(idx) * 0.12)
			_perform_aoe_at(p_pos, er_rad, 2.0, 14.5 if idx == 2 else 6.5, 6.2, 0.72, false, Color(1.0, 0.4, 0.08), false, idx == 2)
		return

	if _special_mode == "flame_meteor":
		if not _attack_hit_done and is_on_floor():
			_attack_hit_done = true
			var center := global_position
			var fm_rad := float(_active_move.get("radius", 3.8))
			VfxHelper.spawn_flame_pillar(vfx_parent, center, 5.8, fm_rad, Color(1.0, 0.32, 0.05), 0.42)
			VfxHelper.spawn_shockwave_ring_exact(vfx_parent, center + Vector3(0.0, 0.15, 0.0), Color(1.0, 0.55, 0.12), fm_rad, 0.34)
			VfxHelper.spawn_floor_decal(vfx_parent, center, fm_rad, "magma", 3.0)
			VfxHelper.spawn_dust(vfx_parent, center, 6)
			if camera_rig:
				camera_rig.add_shake(0.75)
				camera_rig.add_fov_punch(5.5)
			SfxHelper.play(vfx_parent, "ko", -5.0, 1.15)
			_perform_aoe_at(center, fm_rad, _active_move["damage"], _active_move["kb_horiz"], _active_move["kb_vert"], _active_move["hitstun"], false, _active_move["fx_color"], true, true)
			_attack_elapsed = windup + active
		return

	if _special_mode in [
		"sasuke_chidori_dive", "zoro_tiger_hunt", "luffy_gigant_axe",
		"naruto_oodama_drop", "kaido_dragon_twister", "magma_crimson_drop",
		"ice_glacier_drop", "law_takt_air", "shanks_divine_dive",
		"itachi_crow_storm", "pain_almighty_drop", "yasuo_airblade",
		"leesin_resonating_drop", "zed_shadow_drop", "lux_prismatic_drop",
		"gravity_meteor_slam"
	]:
		if not _attack_hit_done and is_on_floor():
			_attack_hit_done = true
			var center := global_position
			var col: Color = _active_move.get("fx_color", Color.WHITE)
			var dive_r := float(_active_move.get("radius", 4.4))
			match _special_mode:
				"sasuke_chidori_dive":
					VfxHelper.spawn_lightning_bolt(vfx_parent, center + Vector3(0.0, 10.0, 0.0), center + Vector3(0.0, 0.2, 0.0), col, 8, 0.34)
					VfxHelper.spawn_haki_lightning(vfx_parent, center + Vector3(0.0, 0.9, 0.0), dive_r, 8, 0.36)
				"zoro_tiger_hunt", "yasuo_airblade":
					VfxHelper.spawn_dragon_twister(vfx_parent, center, dive_r * 0.62, 4.4, col, 0.56)
					VfxHelper.spawn_slash_arc_exact(vfx_parent, center + Vector3(0.0, 1.0, 0.0), facing_dir, col, dive_r, 0.26, 36.0, "wind_blade")
				"luffy_gigant_axe":
					VfxHelper.spawn_haki_lightning(vfx_parent, center + Vector3(0.0, 0.8, 0.0), dive_r, 9, 0.42)
					VfxHelper.spawn_floor_decal(vfx_parent, center, dive_r, "magma", 2.2)
				"naruto_oodama_drop":
					VfxHelper.spawn_rasengan_vortex(vfx_parent, center + Vector3(0.0, 1.1, 0.0), minf(dive_r * 0.65, 2.6), Color(0.90, 0.99, 1.0), col, 0.50)
				"kaido_dragon_twister":
					VfxHelper.spawn_dragon_twister(vfx_parent, center, dive_r * 0.62, 5.4, Color(0.42, 0.68, 1.0), 0.65)
					VfxHelper.spawn_haki_lightning(vfx_parent, center + Vector3(0.0, 1.0, 0.0), dive_r, 10, 0.45)
				"magma_crimson_drop":
					VfxHelper.spawn_magma_fist(vfx_parent, center + Vector3(0.0, 5.5, 0.0), Vector3.DOWN, 5.5, clampf(dive_r * 0.24, 0.72, 1.10), 0.42)
					VfxHelper.spawn_floor_decal(vfx_parent, center, dive_r, "magma", 3.0)
				"ice_glacier_drop":
					VfxHelper.spawn_ice_spikes(vfx_parent, center, 10, dive_r, 0.72)
				"law_takt_air":
					VfxHelper.spawn_room_dome(vfx_parent, center, dive_r, 0.65)
				"shanks_divine_dive":
					VfxHelper.spawn_haki_lightning(vfx_parent, center + Vector3(0.0, 1.0, 0.0), dive_r, 12, 0.48)
					VfxHelper.spawn_slash_arc_exact(vfx_parent, center + Vector3(0.0, 1.0, 0.0), facing_dir, col, dive_r, 0.28, -22.0, "lightning_haki")
				"itachi_crow_storm":
					VfxHelper.spawn_crow_swarm(vfx_parent, center + Vector3(0.0, 1.2, 0.0), facing_dir, 14, 0.58)
					VfxHelper.spawn_amaterasu_flames(vfx_parent, center, dive_r * 0.85, 0.95)
				"pain_almighty_drop":
					VfxHelper.spawn_double_shell_orb(vfx_parent, center + Vector3(0.0, 1.0, 0.0), dive_r, Color.WHITE, col, 0.48)
				"leesin_resonating_drop":
					VfxHelper.spawn_haki_lightning(vfx_parent, center + Vector3(0.0, 0.8, 0.0), dive_r, 7, 0.36)
				"zed_shadow_drop":
					VfxHelper.spawn_shadow_clone_strike(vfx_parent, center + Vector3(0.0, 1.0, 0.0), facing_dir, col, 0.38)
					VfxHelper.spawn_slash_arc_exact(vfx_parent, center + Vector3(0.0, 1.0, 0.0), facing_dir, col, dive_r, 0.26, 40.0, "shadow_cyber")
				"lux_prismatic_drop":
					VfxHelper.spawn_double_shell_orb(vfx_parent, center + Vector3(0.0, 1.0, 0.0), dive_r, Color.WHITE, col, 0.46)
					VfxHelper.spawn_floor_decal(vfx_parent, center, dive_r, "light", 2.4)
				"gravity_meteor_slam":
					VfxHelper.spawn_double_shell_orb(vfx_parent, center + Vector3(0.0, 0.9, 0.0), dive_r, Color(0.95, 0.85, 1.0), col, 0.45)
			VfxHelper.spawn_shockwave_ring_exact(vfx_parent, center + Vector3(0.0, 0.16, 0.0), col, dive_r, 0.32)
			VfxHelper.spawn_dust(vfx_parent, center, 5)
			if camera_rig:
				camera_rig.add_shake(0.68)
				camera_rig.add_fov_punch(5.0)
			SfxHelper.play(vfx_parent, "ko", -5.0, 1.1)
			var freeze_t := 1.4 if _special_mode == "ice_glacier_drop" else 0.0
			_perform_aoe_at(center, _active_move["radius"], _active_move["damage"], _active_move["kb_horiz"], _active_move["kb_vert"], _active_move["hitstun"], false, col, _active_move.get("breaks_guard", false), _active_move.get("causes_knockdown", true), freeze_t, false, 8.0, bool(_active_move.get("opens_chase", false)))
			_attack_elapsed = windup + active
		return

	if _special_mode in [
		"naruto_twin_rasen", "kaido_ragnaraku", "kaido_flaming_dragon",
		"itachi_crow_dash", "pain_asura_rush", "zed_shadow_dash", "lux_prism_dash",
		"leesin_iron_rush", "luffy_jet_rifle", "sasuke_lightning_dash",
		"magma_hound_dash", "ice_capsule_dash", "light_kick_beam",
		"law_takt_surge", "shanks_charge", "yasuo_gale_dash", "zoro_asura_dash"
	]:
		var yaw := atan2(facing_dir.x, facing_dir.z)
		var col: Color = _active_move.get("fx_color", Color.WHITE)
		if _multi_hit_stage < 3 and active_progress >= float(_multi_hit_stage) / 3.0:
			if _special_mode == "zed_shadow_dash" and _multi_hit_stage == 0:
				active_zed_shadow_pos = _find_safe_blink_pos(global_position, global_position)
				active_zed_shadow_facing = facing_dir
				active_zed_shadow_timer = 4.5
				active_zed_shadow_attack_timer = 0.28
				_zed_shadow_vfx_cd = 0.0
			_multi_hit_stage += 1
			VfxHelper.spawn_afterimage(vfx_parent, global_position + Vector3(0.0, 0.85, 0.0), 0.36, 1.65, col, yaw, 0.45)
			if _special_mode == "itachi_crow_dash":
				VfxHelper.spawn_crow_swarm(vfx_parent, global_position + Vector3(0.0, 1.0, 0.0), facing_dir, 6, 0.40)
			elif _special_mode == "zed_shadow_dash":
				VfxHelper.spawn_shadow_clone_strike(vfx_parent, global_position + Vector3(0.0, 1.0, 0.0), facing_dir, col, 0.30)
		if not _attack_hit_done and (active_progress >= 0.45 or _special_mode == "kaido_flaming_dragon"):
			var is_kaido_flame := (_special_mode == "kaido_flaming_dragon")
			var d_raw_r := float(_active_move.get("radius", 2.4))
			var d_c_off := d_raw_r * 0.55
			var d_eff_r := d_raw_r * 0.72 + 0.5
			var d_reach := d_c_off + d_eff_r
			var hit := _perform_melee_check(d_raw_r, 6.0 if is_kaido_flame else float(_active_move.get("damage", 6.0)), 3.5 if is_kaido_flame else float(_active_move.get("kb_horiz", 17.0)), 2.0 if is_kaido_flame else float(_active_move.get("kb_vert", 5.8)), float(_active_move.get("hitstun", 0.85)), false, _active_move.get("opens_chase", false), col, _active_move.get("breaks_guard", false), false if is_kaido_flame else _active_move.get("causes_knockdown", true), 1.15 if _special_mode == "ice_capsule_dash" else 0.0)
			if hit or active_progress >= 0.72:
				_attack_hit_done = true
				var cx := global_position + Vector3(0.0, 1.0, 0.0) + facing_dir * d_c_off
				var ring_rad := d_eff_r
				var ring_pos := cx * Vector3(1.0, 0.0, 1.0) + Vector3(0.0, maxf(global_position.y, 0.0) + 0.16, 0.0)
				match _special_mode:
					"naruto_twin_rasen":
						VfxHelper.spawn_rasengan_vortex(vfx_parent, cx, minf(d_eff_r, 2.4), Color.WHITE, col, 0.48)
					"kaido_ragnaraku":
						VfxHelper.spawn_haki_lightning(vfx_parent, cx, d_eff_r, 10, 0.44)
						VfxHelper.spawn_slash_arc_exact(vfx_parent, cx, facing_dir, col, d_eff_r, 0.26, 22.0, "lightning_haki")
						VfxHelper.spawn_floor_decal(vfx_parent, ring_pos, d_eff_r, "magma", 2.4)
					"kaido_flaming_dragon":
						var k_fd_m := _get_move_hitbox_metrics(_active_move, "kaido_flaming_dragon")
						var k_aoe_cx := global_position + Vector3(0.0, 1.0, 0.0) + facing_dir * float(k_fd_m.get("center_offset", 0.9))
						var k_aoe_r := float(k_fd_m.get("eff_radius", 3.1))
						var fd_orig := _get_attack_emit_transform("chest").origin
						var fd_fwd := clampf((fd_orig - global_position).dot(facing_dir), 0.0, 2.0)
						var fd_len := maxf(1.5, (0.9 + k_aoe_r) - fd_fwd)
						VfxHelper.spawn_energy_beam(vfx_parent, fd_orig, facing_dir, fd_len, 0.72, Color(1.0, 0.75, 0.25), Color(1.0, 0.24, 0.04), 0.48)
						VfxHelper.spawn_dragon_twister(vfx_parent, k_aoe_cx, k_aoe_r * 0.62, 5.0, Color(1.0, 0.36, 0.06), 0.65)
						VfxHelper.spawn_haki_lightning(vfx_parent, k_aoe_cx, k_aoe_r, 12, 0.48)
						_perform_aoe_at(k_aoe_cx, k_aoe_r, 12.0, 21.0, 8.2, 1.02, false, col, true, true, 0.0, true, 8.2)
						ring_rad = k_aoe_r
						ring_pos = k_aoe_cx * Vector3(1.0, 0.0, 1.0) + Vector3(0.0, maxf(global_position.y, 0.0) + 0.16, 0.0)
					"itachi_crow_dash":
						VfxHelper.spawn_amaterasu_flames(vfx_parent, ring_pos, d_eff_r * 0.85, 0.85)
					"pain_asura_rush":
						var po := _get_attack_emit_transform().origin
						var pf := clampf((po - global_position).dot(facing_dir), 0.0, d_reach * 0.5)
						VfxHelper.spawn_energy_beam(vfx_parent, po, facing_dir, maxf(1.2, d_reach - pf), clampf(d_eff_r * 0.42, 0.45, 0.85), Color.WHITE, col, 0.36)
					"zed_shadow_dash":
						VfxHelper.spawn_slash_arc_exact(vfx_parent, cx, facing_dir, col, d_eff_r, 0.24, 38.0, "shadow_cyber")
					"lux_prism_dash":
						var lo := _get_attack_emit_transform().origin
						var lf := clampf((lo - global_position).dot(facing_dir), 0.0, d_reach * 0.5)
						VfxHelper.spawn_energy_beam(vfx_parent, lo, facing_dir, maxf(1.2, d_reach - lf), clampf(d_eff_r * 0.42, 0.45, 0.85), Color.WHITE, col, 0.40)
					"leesin_iron_rush", "luffy_jet_rifle":
						VfxHelper.spawn_elemental_attack_vfx(vfx_parent, global_position + Vector3(0.0, 0.95, 0.0), facing_dir, _resolve_move_vfx_element(_active_move, _special_mode), d_reach, d_eff_r, col, true, d_c_off, 14.0, 0.24)
					"sasuke_lightning_dash":
						VfxHelper.spawn_haki_lightning(vfx_parent, cx, d_eff_r, 8, 0.36)
					"magma_hound_dash":
						var mo := _get_attack_emit_transform().origin
						var mf := clampf((mo - global_position).dot(facing_dir), 0.0, d_reach * 0.5)
						VfxHelper.spawn_magma_fist(vfx_parent, mo, facing_dir, maxf(1.2, d_reach - mf - 0.65), 0.65, 0.40)
					"ice_capsule_dash":
						VfxHelper.spawn_ice_spikes(vfx_parent, ring_pos, 8, d_eff_r, 0.68)
					"light_kick_beam":
						var ko := _get_attack_emit_transform().origin
						var kf := clampf((ko - global_position).dot(facing_dir), 0.0, d_reach * 0.5)
						VfxHelper.spawn_energy_beam(vfx_parent, ko, facing_dir, maxf(1.2, d_reach - kf), clampf(d_eff_r * 0.42, 0.45, 0.85), Color.WHITE, col, 0.38)
					"law_takt_surge":
						VfxHelper.spawn_room_dome(vfx_parent, ring_pos, d_eff_r, 0.52)
					"shanks_charge":
						VfxHelper.spawn_slash_arc_exact(vfx_parent, cx, facing_dir, col, d_eff_r, 0.26, -20.0, "lightning_haki")
						VfxHelper.spawn_haki_lightning(vfx_parent, cx, d_eff_r, 8, 0.38)
					"yasuo_gale_dash":
						VfxHelper.spawn_dragon_twister(vfx_parent, ring_pos, d_eff_r * 0.62, 4.0, col, 0.48)
					"zoro_asura_dash":
						VfxHelper.spawn_slash_arc_exact(vfx_parent, cx, facing_dir, col, d_eff_r, 0.26, 30.0, "wind_blade")
						VfxHelper.spawn_slash_arc_exact(vfx_parent, cx, facing_dir, Color(0.85, 1.0, 0.92), d_eff_r * 0.94, 0.26, -30.0, "wind_blade")
				VfxHelper.spawn_shockwave_ring_exact(vfx_parent, ring_pos, col, ring_rad, 0.28)
				SfxHelper.play(vfx_parent, "hit_heavy", -4.0, 1.08)
				if camera_rig:
					camera_rig.add_shake(0.58)
					camera_rig.add_fov_punch(4.8)
		return

	if _special_mode == "cyber_phantom":
		var yaw := atan2(facing_dir.x, facing_dir.z)
		if _multi_hit_stage < 4 and active_progress >= float(_multi_hit_stage) / 4.0:
			_multi_hit_stage += 1
			VfxHelper.spawn_afterimage(vfx_parent, global_position + Vector3(0.0, 0.85, 0.0), 0.38, 1.65, Color(0.15, 0.95, 1.0), yaw, 0.55)
		if not _attack_hit_done:
			var cp_rad := 2.8
			var cp_off := cp_rad * 0.55
			var cp_eff := cp_rad * 0.72 + 0.5
			var landed := _perform_melee_check(cp_rad, _active_move["damage"], _active_move["kb_horiz"], _active_move["kb_vert"], _active_move["hitstun"], false, false, _active_move["fx_color"], false, true)
			if landed:
				_attack_hit_done = true
				VfxHelper.spawn_elemental_attack_vfx(vfx_parent, global_position + Vector3(0.0, 0.95, 0.0), facing_dir, "shadow_cyber", cp_off + cp_eff, cp_eff, Color(0.18, 0.92, 1.0), true, cp_off, 24.0, 0.24)
				if camera_rig:
					camera_rig.add_fov_punch(5.0)
		return

	if _special_mode == "brawler_air_c":
		var ac_kbh := clampf(float(_active_move.get("kb_horiz", 1.2)), 0.35, 1.50)
		var ac_hits := 3 if body_morph_id == BODY_MORPH.BODY_AGILE else 2
		while _multi_hit_stage < ac_hits and active_progress >= float(_multi_hit_stage) / float(ac_hits):
			var is_fin_ac := (_multi_hit_stage == ac_hits - 1)
			_multi_hit_stage += 1
			if body_morph_id == BODY_MORPH.BODY_AGILE and not is_on_floor() and _attack_landed_this_move:
				# Subtle anti-gravity cushion ONLY on actual hit (ZERO free upward hover on whiff!)
				velocity.y = maxf(velocity.y, 1.3 if not is_fin_ac else 0.0)
			_spawn_attack_vfx()
			var sub_d := float(_active_move.get("damage", 3.2)) / float(ac_hits) if body_morph_id != "" else (1.7 if is_fin_ac else 1.5)
			var sub_kbv := (float(_active_move.get("kb_vert", 4.8)) if is_fin_ac else 3.4) if body_morph_id != "" else (2.2 if is_fin_ac else 1.8)
			var sub_stun := (float(_active_move.get("hitstun", 0.86)) if is_fin_ac else 0.50) if body_morph_id != "" else (0.50 if is_fin_ac else 0.38)
			_perform_move_basic_hit(is_fin_ac, sub_d, ac_kbh if is_fin_ac else minf(ac_kbh, 0.45), sub_kbv, sub_stun, is_fin_ac and body_morph_id != "", _active_move["fx_color"], false, false, false, 8.0)
		return

	if _special_mode == "agile_air_chain":
		var req_ac_imp := float(_active_move.get("impact_progress", 0.0))
		if not _attack_hit_done and active_progress >= req_ac_imp:
			_attack_hit_done = true
			_multi_hit_stage = maxi(_multi_hit_stage, 1)
			_spawn_attack_vfx()
			var ac_kd := bool(_active_move.get("causes_knockdown", false))
			var ac_hit := _perform_move_basic_hit(
				true,
				float(_active_move["damage"]),
				float(_active_move["kb_horiz"]),
				float(_active_move["kb_vert"]),
				float(_active_move["hitstun"]),
				bool(_active_move.get("opens_chase", false)),
				_active_move["fx_color"],
				bool(_active_move.get("breaks_guard", false)),
				ac_kd,
				bool(_active_move.get("causes_bounce", false)),
				float(_active_move.get("bounce_vy", 6.0))
			)
			if ac_hit and not is_on_floor():
				if ac_kd or float(_active_move.get("kb_vert", 0.0)) <= -6.0:
					velocity.y = minf(velocity.y, -7.5)
				else:
					# Synchronized anti-gravity hit cushion on actual hit so Air C -> C -> X never desyncs or whiffs!
					if is_instance_valid(_last_attack_target) and not _last_attack_target.is_dead_or_respawning:
						velocity.y = clampf(_last_attack_target.velocity.y + 0.35, 4.2, 5.6)
						var to_at := _last_attack_target.global_position - global_position
						to_at.y = 0.0
						var ad := to_at.length()
						if ad > 0.85:
							var pull_v := clampf((ad - 0.78) * 5.2, 0.0, 5.5)
							velocity.x = (to_at.x / ad) * pull_v
							velocity.z = (to_at.z / ad) * pull_v
					else:
						velocity.y = maxf(velocity.y, 4.8)
		return

	if _special_mode == "air_dive":
		var dive_total_hits := maxi(1, int(_active_move.get("hits", 1)))
		if dive_total_hits >= 2:
			var bounce_flag2: bool = bool(_active_move.get("causes_bounce", false))
			var bounce_v2: float = float(_active_move.get("bounce_vy", 8.2))
			var air_kd2: bool = bool(_active_move.get("causes_knockdown", body_morph_id == ""))
			var air_chase2: bool = bool(_active_move.get("opens_chase", false))
			if _multi_hit_stage == 0:
				var h1 := _perform_melee_check(_active_move["radius"], float(_active_move["damage"]) * 0.45, 0.35, -2.0, 0.55, false, false, _active_move["fx_color"], false, false)
				if h1 or is_on_floor() or active_progress >= 0.45:
					_multi_hit_stage = 1
					_spawn_attack_vfx()
			elif _multi_hit_stage == 1 and (active_progress >= 0.35 or is_on_floor()):
				var h2 := _perform_melee_check(_active_move["radius"], float(_active_move["damage"]) * 0.55, _active_move["kb_horiz"], _active_move["kb_vert"], _active_move["hitstun"], _active_move["is_strong_mp"], air_chase2, _active_move["fx_color"], false, air_kd2, 0.0, bounce_flag2, bounce_v2)
				if h2 or is_on_floor() or active_progress >= 0.85:
					_multi_hit_stage = 2
					_attack_hit_done = true
					_combo_kind = "c"
					_combo_step = 0
					_combo_reset_timer = 0.88
					VfxHelper.spawn_shockwave_ring(vfx_parent, global_position + Vector3(0.0, 0.15, 0.0), _active_move["fx_color"], 0.4, 3.6, 0.24)
					if not is_on_floor():
						velocity.y = minf(velocity.y, -12.0)
					_attack_elapsed = windup + active
			return
		if not _attack_hit_done:
			var bounce_flag: bool = bool(_active_move.get("causes_bounce", false))
			var bounce_v: float = float(_active_move.get("bounce_vy", 8.2))
			var air_kd: bool = bool(_active_move.get("causes_knockdown", body_morph_id == ""))
			var air_chase: bool = bool(_active_move.get("opens_chase", false))
			var hit_landed := _perform_melee_check(_active_move["radius"], _active_move["damage"], _active_move["kb_horiz"], _active_move["kb_vert"], _active_move["hitstun"], _active_move["is_strong_mp"], air_chase, _active_move["fx_color"], false, air_kd, 0.0, bounce_flag, bounce_v)
			if hit_landed or is_on_floor():
				_attack_hit_done = true
				_combo_kind = "c"
				_combo_step = 0
				_combo_reset_timer = 0.88
				_spawn_attack_vfx()
				VfxHelper.spawn_shockwave_ring(vfx_parent, global_position + Vector3(0.0, 0.15, 0.0), _active_move["fx_color"], 0.4, 3.6, 0.24)
				if is_on_floor() and not hit_landed:
					_perform_melee_check(_active_move["radius"], _active_move["damage"], _active_move["kb_horiz"], _active_move["kb_vert"], _active_move["hitstun"], _active_move["is_strong_mp"], air_chase, _active_move["fx_color"], false, air_kd, 0.0, bounce_flag, bounce_v)
				elif not is_on_floor():
					velocity.y = minf(velocity.y, -12.0)
				_attack_elapsed = windup + active
		return

	if _special_mode == "hammer_cyclone":
		var hc_sc := _get_awakened_dmg_scale(6.2)
		facing_dir = facing_dir.rotated(Vector3.UP, 0.55)
		while _multi_hit_stage < 4 and active_progress >= float(_multi_hit_stage) / 4.0:
			var is_fin := (_multi_hit_stage == 3)
			_multi_hit_stage += 1
			var cyc_r := 3.1
			VfxHelper.spawn_elemental_attack_vfx(vfx_parent, global_position + Vector3(0.0, 0.9, 0.0), facing_dir, "ice_prism", cyc_r, cyc_r, Color(0.78, 0.32, 1.0), is_fin, 0.0, 28.0 if is_fin else -16.0, 0.22)
			VfxHelper.spawn_shockwave_ring_exact(vfx_parent, global_position + Vector3(0.0, 0.16, 0.0), Color(0.78, 0.32, 1.0), cyc_r, 0.22)
			_perform_aoe_at(global_position + Vector3(0.0, 0.8, 0.0), cyc_r, (2.2 if is_fin else 1.4) * hc_sc, 18.0 if is_fin else 4.0, 6.2 if is_fin else 1.5, 0.8 if is_fin else 0.35, false, Color(0.8, 0.3, 1.0), false, is_fin)
		return

	if _special_mode == "aim_cyber_twin":
		if _multi_hit_stage == 0:
			_multi_hit_stage = 1
			_spawn_custom_projectile(CombatProjectile.ProjKind.CYBER_WAVE, facing_dir, 28.0, 1.1, 2.5, 8.0, 2.0, 0.42, false, 4.0, false, 0.0, 0.0, "cyber_plasma_slash")
		elif _multi_hit_stage == 1 and active_progress >= 0.48:
			_multi_hit_stage = 2
			_spawn_custom_projectile(CombatProjectile.ProjKind.CYBER_WAVE, facing_dir, 28.0, 1.1, 2.7, 11.5, 3.0, 0.50, false, 4.0, false, 0.0, 0.0, "cyber_plasma_slash")
		return

	if _special_mode == "rubber_gatling":
		# Luffy Gear 2 Jet Gatling: crisp straight 3.85m x 0.72m elastic punch tunnel (no 360 AoE bloat)!
		var rg_sc := _get_awakened_dmg_scale(18.0)
		var g_len := 3.85
		var g_wid := 0.72
		while _multi_hit_stage < 4 and active_progress >= float(_multi_hit_stage) / 4.0:
			var is_fin := (_multi_hit_stage == 3)
			_multi_hit_stage += 1
			var g_emit := _get_attack_emit_transform("right_hand").origin
			VfxHelper.spawn_gatling_fists(vfx_parent, global_position + Vector3(0.0, 1.0, 0.0), facing_dir, 7 if is_fin else 4, g_len)
			if is_fin:
				VfxHelper.spawn_rubber_arm(vfx_parent, g_emit, facing_dir, maxf(1.4, g_len - 0.3), 0.44, 0.28)
				VfxHelper.spawn_shockwave_ring_exact(vfx_parent, global_position + Vector3(0.0, 0.16, 0.0) + facing_dir * (g_len * 0.55), Color(1.0, 0.22, 0.24), g_wid * 1.4, 0.24)
				VfxHelper.spawn_haki_lightning(vfx_parent, global_position + Vector3(0.0, 1.0, 0.0) + facing_dir * (g_len * 0.55), g_wid * 1.5, 6, 0.34)
				if camera_rig:
					camera_rig.add_shake(0.76)
					camera_rig.add_fov_punch(5.5)
					camera_rig.trigger_impact_frame(2, Color(0.96, 0.18, 0.24), 0.24)
			SfxHelper.play(vfx_parent, "hit_critical" if is_fin else "hit_light", -4.5 if is_fin else -6.5, 1.0 if is_fin else (1.02 + float(_multi_hit_stage) * 0.08))
			_perform_line_pierce(g_len, g_wid, (6.6 if is_fin else 3.8) * rg_sc, 21.0 if is_fin else 1.2, 7.2 if is_fin else 0.5, 0.96 if is_fin else 0.38, Color(0.96, 0.18, 0.24), true if is_fin else false, is_fin, false, 0.0, is_fin, 8.3)
		return

	if _special_mode == "aim_chidori":
		# Sasuke/Kakashi Chidori: zigzag 3D lightning bolts + high-speed guard-breaking pierce!
		var ch_raw := 2.5
		var ch_off := ch_raw * 0.55
		var ch_eff := ch_raw * 0.72 + 0.5
		if _multi_hit_stage < 4 and active_progress >= float(_multi_hit_stage) / 4.0:
			_multi_hit_stage += 1
			var p_from := global_position + Vector3(0.0, 1.0, 0.0) - facing_dir * 0.6
			var p_to := global_position + Vector3(0.0, 1.0, 0.0) + facing_dir * (ch_off + ch_eff * 0.8)
			VfxHelper.spawn_lightning_bolt(vfx_parent, p_from, p_to, Color(0.28, 0.84, 1.0), 6, 0.22)
		if not _attack_hit_done:
			var landed := _perform_melee_check(ch_raw, _active_move["damage"], _active_move["kb_horiz"], _active_move["kb_vert"], _active_move["hitstun"], false, false, _active_move["fx_color"], true, true)
			if landed:
				_attack_hit_done = true
				VfxHelper.spawn_elemental_attack_vfx(vfx_parent, global_position + Vector3(0.0, 0.95, 0.0), facing_dir, "lightning_haki", ch_off + ch_eff, ch_eff, Color(0.35, 0.90, 1.0), true, ch_off, 16.0, 0.24)
				if camera_rig:
					camera_rig.add_shake(0.6)
					camera_rig.add_fov_punch(5.0)
		return

	if _special_mode == "zoro_sanzen_sekai":
		# Zoro Santoryu Ogi: Sanzen Sekai 1:1 aligned triple green X-slashes (eff_r=2.95m, c_off=1.87m)!
		var zs_raw := 3.4
		var zs_off := zs_raw * 0.55
		var zs_eff := zs_raw * 0.72 + 0.5
		if _multi_hit_stage < 3 and active_progress >= float(_multi_hit_stage) / 3.0:
			_multi_hit_stage += 1
			var yaw := atan2(facing_dir.x, facing_dir.z)
			VfxHelper.spawn_afterimage(vfx_parent, global_position + Vector3(0.0, 0.85, 0.0), 0.38, 1.65, Color(0.20, 0.96, 0.58), yaw, 0.50)
		if not _attack_hit_done:
			var landed := _perform_melee_check(zs_raw, _active_move["damage"], _active_move["kb_horiz"], _active_move["kb_vert"], _active_move["hitstun"], false, false, _active_move["fx_color"], true, true)
			if landed or active_progress >= 0.72:
				_attack_hit_done = true
				var cx := global_position + Vector3(0.0, 1.0, 0.0) + facing_dir * zs_off
				VfxHelper.spawn_slash_arc_exact(vfx_parent, cx, facing_dir, Color(0.20, 0.96, 0.58), zs_eff, 0.28, 22.0, "wind_blade")
				VfxHelper.spawn_slash_arc_exact(vfx_parent, cx + Vector3(0.0, 0.30, 0.0), facing_dir.rotated(Vector3.UP, 0.45), Color(0.85, 1.0, 0.92), zs_eff * 0.96, 0.28, -24.0, "wind_blade")
				VfxHelper.spawn_shockwave_ring_exact(vfx_parent, cx * Vector3(1.0, 0.0, 1.0) + Vector3(0.0, 0.16, 0.0), Color(0.20, 0.96, 0.58), zs_eff, 0.30)
				VfxHelper.spawn_haki_lightning(vfx_parent, cx, zs_eff, 9, 0.42)
				if camera_rig:
					camera_rig.add_shake(0.70)
					camera_rig.add_fov_punch(5.5)
					camera_rig.trigger_slowmo(0.26, 0.14)
					camera_rig.trigger_impact_frame(2, Color(0.20, 0.96, 0.58), 0.22)
		return

	if _special_mode == "aim_rasengan":
		# Naruto Rasengan rush + swirling spiral chakra dome detonation 1:1 at hit center!
		var r_raw := 2.5
		var r_off := r_raw * 0.55
		var r_eff := r_raw * 0.72 + 0.5
		if _multi_hit_stage < 3 and active_progress >= float(_multi_hit_stage) / 3.0:
			_multi_hit_stage += 1
			VfxHelper.spawn_shockwave_ring(vfx_parent, global_position + Vector3(0.0, 0.95, 0.0) + facing_dir * 0.8, Color(0.32, 0.88, 1.0), 0.22, 1.8, 0.16)
		if not _attack_hit_done:
			var landed := _perform_melee_check(r_raw, _active_move["damage"], _active_move["kb_horiz"], _active_move["kb_vert"], _active_move["hitstun"], false, false, _active_move["fx_color"], true, true)
			if landed:
				_attack_hit_done = true
				var det_pos := global_position + Vector3(0.0, 1.0, 0.0) + facing_dir * r_off
				VfxHelper.spawn_energy_dome(vfx_parent, det_pos, r_eff, Color(0.28, 0.86, 1.0), 0.45)
				VfxHelper.spawn_double_shell_orb(vfx_parent, det_pos, r_eff, Color(0.88, 0.98, 1.0), Color(0.24, 0.82, 1.0), 0.48)
				VfxHelper.spawn_shockwave_ring_exact(vfx_parent, det_pos * Vector3(1.0, 0.0, 1.0) + Vector3(0.0, 0.16, 0.0), Color(0.32, 0.88, 1.0), r_eff, 0.28)
				SfxHelper.play(vfx_parent, "guard_break", -4.0, 1.15)
				if camera_rig:
					camera_rig.add_shake(0.68)
					camera_rig.add_fov_punch(5.0)
		return

	if _special_mode == "magma_meteor_rain":
		# Akainu Ryusei Kazan (Meteor Volcano): 5 volcanic magma meteors synced 1:1 with wave AoE radius!
		var mm_sc := _get_awakened_dmg_scale(18.0)
		var aim_c := _get_locked_aim_point(5.5)
		while _multi_hit_stage < 5 and active_progress >= float(_multi_hit_stage) / 5.0:
			var idx := _multi_hit_stage
			_multi_hit_stage += 1
			var ang := float(idx) * 1.2566
			var spread := Vector3.ZERO if idx == 0 else Vector3(cos(ang) * 2.0, 0.0, sin(ang) * 2.0)
			var drop_p := aim_c + spread
			var is_fin := (idx == 4)
			var m_rad := 3.2 if is_fin else 2.6
			VfxHelper.spawn_magma_meteor(vfx_parent, drop_p)
			VfxHelper.spawn_shockwave_ring_exact(vfx_parent, drop_p * Vector3(1.0, 0.0, 1.0) + Vector3(0.0, 0.14, 0.0), Color(1.0, 0.26, 0.04), m_rad, 0.28)
			SfxHelper.play(vfx_parent, "hit_heavy", -6.0, 0.72 + float(idx) * 0.06)
			if camera_rig:
				camera_rig.add_shake(0.45)
			_perform_aoe_at(drop_p, m_rad, (5.6 if is_fin else 3.1) * mm_sc, 18.5 if is_fin else 5.5, 7.0 if is_fin else 2.4, 0.92 if is_fin else 0.45, false, Color(1.0, 0.24, 0.03), true, is_fin)
		return

	if _special_mode == "aim_ice_time":
		# Aokiji Ice Time: high-speed frost skate rush -> freezes opponent solid (<=1.15s)!
		if _multi_hit_stage < 3 and active_progress >= float(_multi_hit_stage) / 3.0:
			_multi_hit_stage += 1
			VfxHelper.spawn_foot_dust(vfx_parent, global_position + Vector3(0.0, 0.16, 0.0), Color(0.55, 0.96, 1.0))
		if not _attack_hit_done:
			var it_raw := 2.5
			var it_off := it_raw * 0.55
			var it_eff := it_raw * 0.72 + 0.5
			var landed := _perform_melee_check(it_raw, float(_active_move.get("damage", 4.5)), _active_move["kb_horiz"], _active_move["kb_vert"], minf(float(_active_move["hitstun"]), 1.15), false, false, _active_move["fx_color"], true, false, FREEZE_MAX_DURATION)
			if landed:
				_attack_hit_done = true
				VfxHelper.spawn_elemental_attack_vfx(vfx_parent, global_position + Vector3(0.0, 0.95, 0.0), facing_dir, "ice_prism", it_off + it_eff, it_eff, Color(0.45, 0.92, 1.0), true, it_off, 14.0, 0.24)
				if camera_rig:
					camera_rig.add_shake(0.48)
					camera_rig.add_fov_punch(4.5)
		return

	if _special_mode == "aim_light_sword":
		# Kizaru Ama-no-Murakumo: 3-hit light-speed golden prism slashes calibrated 1:1!
		var ls_sc := _get_awakened_dmg_scale(5.8)
		var ls_raw := 2.5
		var ls_off := ls_raw * 0.55
		var ls_eff := ls_raw * 0.72 + 0.5
		while _multi_hit_stage < 3 and active_progress >= float(_multi_hit_stage) / 3.0:
			var idx := clampi(_multi_hit_stage, 0, 2)
			_multi_hit_stage += 1
			var is_fin := (idx == 2)
			var tilts := [24.0, -28.0, 82.0]
			VfxHelper.spawn_elemental_attack_vfx(vfx_parent, global_position + Vector3(0.0, 0.95, 0.0), facing_dir, "ice_prism", ls_off + ls_eff, ls_eff, Color(1.0, 0.90, 0.18), is_fin, ls_off, tilts[idx], 0.22)
			SfxHelper.play(vfx_parent, "hit_heavy" if is_fin else "dash", -5.0, 1.25 + float(idx) * 0.15)
			_perform_melee_check(ls_raw, (2.8 if is_fin else 1.6) * ls_sc, 18.0 if is_fin else 4.0, 5.8 if is_fin else 1.5, 0.88 if is_fin else 0.36, false, false, Color(1.0, 0.90, 0.18), is_fin, is_fin)
		return

	if _special_mode == "light_yasakani":
		# Kizaru Yasakani no Magatama: 5-wave golden sky laser barrage calibrated 1:1 to AoE radius!
		var aim_c := _get_locked_aim_point(5.5)
		var sky_o := global_position + Vector3(0.0, 5.8, 0.0)
		var is_air_yasakani := (str(_active_move.get("id", "")) == "j_z_yasakani" or str(_active_move.get("awakened_slot", "")) == "j_x")
		var ly_sc := _get_awakened_dmg_scale(6.0 if is_air_yasakani else 18.0)
		while _multi_hit_stage < 5 and active_progress >= float(_multi_hit_stage) / 5.0:
			var idx := _multi_hit_stage
			_multi_hit_stage += 1
			var is_fin := (idx == 4)
			var y_rad := 3.8 if is_fin else 3.2
			for b_i in 2:
				var ang_y := randf() * TAU
				var dist_y := randf_range(0.2, y_rad * 0.72)
				var jitter := Vector3(cos(ang_y) * dist_y, 0.0, sin(ang_y) * dist_y)
				VfxHelper.spawn_light_beam(vfx_parent, sky_o + jitter * 0.3, aim_c + jitter, 0.28 if is_fin else 0.20, 0.28)
			VfxHelper.spawn_shockwave_ring_exact(vfx_parent, aim_c + Vector3(0.0, 0.14, 0.0), Color(1.0, 0.90, 0.22), y_rad, 0.26)
			if is_fin:
				VfxHelper.spawn_floor_decal(vfx_parent, aim_c, y_rad, "light", 2.6)
			SfxHelper.play(vfx_parent, "special", -7.0, 1.45 + float(idx) * 0.08)
			if camera_rig:
				camera_rig.add_shake(0.35)
			var wave_dmg := ((1.6 if is_fin else 1.1) if is_air_yasakani else (5.6 if is_fin else 3.1)) * ly_sc
			_perform_aoe_at(aim_c, y_rad, wave_dmg, 18.0 if is_fin else 4.5, 6.4 if is_fin else 2.0, 0.90 if is_fin else 0.40, false, Color(1.0, 0.90, 0.18), true, is_fin)
		return

	if _special_mode == "aim_law_radio":
		# Law Radio Knife / Amputate: trimmed 1.9m cut + Shambles position swap if target is inside persistent ROOM!
		var lr_raw := 1.9
		var lr_off := lr_raw * 0.55
		var lr_eff := lr_raw * 0.72 + 0.5
		if _multi_hit_stage == 0 and active_law_room_timer > 0.0:
			var room_t := _find_enemy_inside_law_room()
			if is_instance_valid(room_t) and global_position.distance_to(room_t.global_position) > 0.8:
				var my_old := global_position
				var tgt_old := room_t.global_position
				global_position = _find_safe_blink_pos(tgt_old, tgt_old - facing_dir * 0.95)
				room_t.global_position = _find_safe_blink_pos(my_old, my_old)
				var to_sw := room_t.global_position - global_position
				to_sw.y = 0.0
				if to_sw.length_squared() > 0.001:
					facing_dir = to_sw.normalized()
					_update_visual_facing()
				VfxHelper.spawn_room_dome(vfx_parent, active_law_room_pos, active_law_room_radius, 0.58)
				var sw_txt := "택티컬 공간 교체!" if (body_morph_id != "" or _has_rig_body_morph()) else "ROOM · 샴블즈 교체!"
				VfxHelper.spawn_floating_text(vfx_parent, global_position + Vector3(0.0, 2.25, 0.0), sw_txt, Color(0.24, 0.96, 1.0), 1.15)
		if _multi_hit_stage < 3 and active_progress >= float(_multi_hit_stage) / 3.0:
			_multi_hit_stage += 1
			var p_from := global_position + Vector3(0.0, 1.0, 0.0) - facing_dir * 0.4
			var p_to := global_position + Vector3(0.0, 1.0, 0.0) + facing_dir * (lr_off + lr_eff * 0.85)
			VfxHelper.spawn_lightning_bolt(vfx_parent, p_from, p_to, Color(0.20, 1.0, 0.74), 6, 0.24)
		if not _attack_hit_done:
			var landed := _perform_melee_check(lr_raw, _active_move["damage"], _active_move["kb_horiz"], _active_move["kb_vert"], _active_move["hitstun"], false, false, _active_move["fx_color"], true, true)
			if landed or active_progress >= 0.72:
				_attack_hit_done = true
				var cx := global_position + Vector3(0.0, 1.0, 0.0) + facing_dir * lr_off
				VfxHelper.spawn_slash_arc_exact(vfx_parent, cx, facing_dir, Color(0.20, 1.0, 0.74), lr_eff, 0.24, 18.0, "lightning_haki")
				VfxHelper.spawn_shockwave_ring_exact(vfx_parent, cx * Vector3(1.0, 0.0, 1.0) + Vector3(0.0, 0.16, 0.0), Color(0.24, 0.96, 0.85), lr_eff, 0.26)
				SfxHelper.play(vfx_parent, "guard_break", -5.0, 1.25)
		return

	if _special_mode == "shanks_kamusari":
		# Shanks Kamusari: directional crimson-black Haki cleave (trimmed 2.6m directional arc)!
		var sk_raw := 2.6
		var sk_off := sk_raw * 0.55
		var sk_eff := sk_raw * 0.72 + 0.5
		if _multi_hit_stage < 4 and active_progress >= float(_multi_hit_stage) / 4.0:
			_multi_hit_stage += 1
			var yaw := atan2(facing_dir.x, facing_dir.z)
			VfxHelper.spawn_afterimage(vfx_parent, global_position + Vector3(0.0, 0.85, 0.0), 0.40, 1.70, Color(0.95, 0.10, 0.22), yaw, 0.55)
		if not _attack_hit_done:
			var landed := _perform_melee_check_origin(global_position, facing_dir, sk_off, sk_eff, 0.35, _active_move["damage"], _active_move["kb_horiz"], _active_move["kb_vert"], _active_move["hitstun"], false, false, _active_move["fx_color"], true, true)
			if landed or active_progress >= 0.65:
				_attack_hit_done = true
				var cx := global_position + Vector3(0.0, 1.05, 0.0) + facing_dir * sk_off
				VfxHelper.spawn_slash_arc_exact(vfx_parent, cx, facing_dir, Color(1.0, 0.12, 0.25), sk_eff, 0.30, -16.0, "lightning_haki")
				VfxHelper.spawn_slash_arc_exact(vfx_parent, cx + Vector3(0.0, 0.18, 0.0), facing_dir, Color(0.18, 0.02, 0.06), sk_eff * 0.94, 0.30, 20.0, "lightning_haki")
				VfxHelper.spawn_haki_lightning(vfx_parent, cx, sk_eff, 12, 0.48)
				VfxHelper.spawn_shockwave_ring_exact(vfx_parent, cx * Vector3(1.0, 0.0, 1.0) + Vector3(0.0, 0.16, 0.0), Color(1.0, 0.12, 0.25), sk_eff, 0.32)
				SfxHelper.play(vfx_parent, "ko", -4.0, 0.90)
				if camera_rig:
					camera_rig.add_shake(0.86)
					camera_rig.add_fov_punch(6.2)
					camera_rig.trigger_slowmo(0.24, 0.16)
					camera_rig.trigger_impact_frame(2, Color(1.0, 0.12, 0.25), 0.26)
		return

	if _special_mode == "aim_yasuo_e":
		# LoL Yasuo Sweeping Blade (E): rapid cyan dash-through slash calibrated 1:1!
		var ye_raw := 2.5
		var ye_off := ye_raw * 0.55
		var ye_eff := ye_raw * 0.72 + 0.5
		if _multi_hit_stage < 3 and active_progress >= float(_multi_hit_stage) / 3.0:
			_multi_hit_stage += 1
			var yaw := atan2(facing_dir.x, facing_dir.z)
			VfxHelper.spawn_afterimage(vfx_parent, global_position + Vector3(0.0, 0.85, 0.0), 0.36, 1.65, Color(0.22, 0.92, 1.0), yaw, 0.50)
		if not _attack_hit_done:
			var landed := _perform_melee_check(ye_raw, _active_move["damage"], _active_move["kb_horiz"], _active_move["kb_vert"], _active_move["hitstun"], false, true, _active_move["fx_color"], false, true)
			if landed or active_progress >= 0.70:
				_attack_hit_done = true
				var cx := global_position + Vector3(0.0, 1.0, 0.0) + facing_dir * ye_off
				VfxHelper.spawn_slash_arc_exact(vfx_parent, cx, facing_dir, Color(0.24, 0.94, 1.0), ye_eff, 0.24, -20.0, "wind_blade")
				VfxHelper.spawn_shockwave_ring_exact(vfx_parent, cx * Vector3(1.0, 0.0, 1.0) + Vector3(0.0, 0.16, 0.0), Color(0.35, 0.96, 1.0), ye_eff, 0.22)
				SfxHelper.play(vfx_parent, "dash", -5.0, 1.40)
		return

	if _special_mode == "yasuo_last_breath":
		# LoL Yasuo Last Breath (R): 3 rapid mid-air X-slashes calibrated 1:1 (eff_r=3.09m, c_off=1.98m)!
		var ylb_raw := 3.6
		var ylb_off := ylb_raw * 0.55
		var ylb_eff := ylb_raw * 0.72 + 0.5
		while _multi_hit_stage < 3 and active_progress >= float(_multi_hit_stage) / 3.0:
			var idx := clampi(_multi_hit_stage, 0, 2)
			_multi_hit_stage += 1
			if idx == 0 and (_is_aiming() or _aim_was_active):
				var best_t: FighterBase = _aim_locked_target if (is_instance_valid(_aim_locked_target) and not _aim_locked_target.is_dead_or_respawning) else null
				if is_instance_valid(best_t):
					var blink_p := best_t.global_position - facing_dir * 1.15 + Vector3(0.0, 0.45, 0.0)
					blink_p = _find_safe_blink_pos(best_t.global_position, blink_p)
					blink_p.y = maxf(blink_p.y, 1.15)
					VfxHelper.spawn_burst(vfx_parent, global_position + Vector3(0.0, 1.0, 0.0), Color(0.25, 0.92, 1.0), 0.35, 2.6, 0.20)
					global_position = blink_p
					velocity.y = 2.0
					var to_t := best_t.global_position - global_position
					to_t.y = 0.0
					if to_t.length_squared() > 0.01:
						facing_dir = to_t.normalized()
					_update_visual_facing()
			var is_fin := (idx == 2)
			var tilts := [38.0, -38.0, 84.0]
			var cx := global_position + Vector3(0.0, 0.95, 0.0) + facing_dir * ylb_off
			VfxHelper.spawn_slash_arc_exact(vfx_parent, cx, facing_dir, Color(0.25, 0.92, 1.0), ylb_eff, 0.24, tilts[idx], "wind_blade")
			if is_fin:
				VfxHelper.spawn_slash_arc_exact(vfx_parent, cx, facing_dir, Color(0.85, 0.99, 1.0), ylb_eff * 0.96, 0.26, -42.0, "wind_blade")
				VfxHelper.spawn_shockwave_ring_exact(vfx_parent, cx * Vector3(1.0, 0.0, 1.0) + Vector3(0.0, 0.16, 0.0), Color(0.25, 0.92, 1.0), ylb_eff, 0.28)
				if camera_rig:
					camera_rig.add_shake(0.76)
					camera_rig.add_fov_punch(5.8)
					camera_rig.trigger_impact_frame(2, Color(0.25, 0.92, 1.0), 0.24)
			SfxHelper.play(vfx_parent, "hit_critical" if is_fin else "dash", -4.5 if is_fin else -5.5, 1.08 if is_fin else (1.15 + float(idx) * 0.18))
			_perform_melee_check(ylb_raw, 7.6 if is_fin else 4.8, 18.5 if is_fin else 1.2, -6.5 if is_fin else 3.2, 1.02 if is_fin else 0.58, false, false, Color(0.25, 0.92, 1.0), true if is_fin else false, is_fin, 0.0, is_fin, 8.4)
		return

	if _special_mode == "aim_leesin_q":
		# LoL Lee Sin Sonic Wave (Q1): fires straight cyan-white sonic wave; NO dash on miss!
		if _multi_hit_stage == 0:
			_multi_hit_stage = 1
			_attack_hit_done = true
			var wave_col := Color(0.60, 0.95, 1.0)
			var muzzle := _get_attack_emit_transform("right_hand").origin + facing_dir * 0.16
			VfxHelper.spawn_shockwave_ring(vfx_parent, muzzle, wave_col, 0.25, 2.4, 0.20)
			VfxHelper.spawn_burst(vfx_parent, muzzle, Color(0.86, 0.98, 1.0), 0.24, 1.6, 0.16)
			SfxHelper.play(vfx_parent, "dash", -5.5, 1.48)
			if projectiles_parent != null:
				var qproj := CombatProjectile.new()
				projectiles_parent.add_child(qproj)
				qproj.global_position = muzzle
				qproj.setup({
					"kind": CombatProjectile.ProjKind.SONIC_WAVE,
					"owner": self,
					"hero_acc_id": get_effective_skill_accessory_id(),
					"move_id": str(_active_move.get("id", "aim_leesin_q")),
					"is_awakened": is_awakened,
					"vfx_style": "leesin_sonic",
					"velocity": facing_dir * (30.0 * PROJ_SPEED_SCALE),
					"gravity": 0.0,
					"damage": float(_active_move.get("damage", 4.5)),
					"kb_horiz": float(_active_move.get("kb_horiz", 4.0)),
					"kb_vert": float(_active_move.get("kb_vert", 1.5)),
					"hitstun": float(_active_move.get("hitstun", 0.50)),
					"hit_radius": 1.05,
					"is_strong_mp": false,
					"gains_mp": false,
					"sonic_mark_duration": 4.0,
					"hit_reaction_kind": str(_active_move.get("hit_reaction_kind", "light")),
					"homing": 0.0,
					"color": wave_col,
					"lifetime": 0.42,
				})
		return

	if _special_mode == "aim_leesin_q2":
		# LoL Lee Sin Resonating Strike (Q2): chases sonic_mark_target + missing-HP bonus damage + consumes mark!
		if _multi_hit_stage == 0:
			_multi_hit_stage = 1
			VfxHelper.spawn_shockwave_ring(vfx_parent, _get_attack_emit_transform("right_foot").origin, Color(0.58, 0.95, 1.0), 0.30, 2.6, 0.22)
		if int(Engine.get_physics_frames()) % 2 == 0:
			var yaw_q2 := atan2(facing_dir.x, facing_dir.z)
			VfxHelper.spawn_afterimage(vfx_parent, global_position + Vector3(0.0, 0.85, 0.0), 0.34, 1.45, Color(0.58, 0.95, 1.0), yaw_q2, 0.42)
		if not _attack_hit_done:
			var hit_q2 := false
			var target_m := sonic_mark_target
			if is_instance_valid(target_m) and not target_m.is_dead_or_respawning:
				if global_position.distance_to(target_m.global_position) <= 2.05:
					var missing_hp := maxf(0.0, target_m.max_hp - target_m.hp)
					var bonus_dmg := clampf(missing_hp * 0.025, 0.0, 1.1)
					var total_q2_dmg := clampf(float(_active_move.get("damage", 5.4)) + bonus_dmg, 4.0, 9.5 if bool(_active_move.get("awakened_skill", false)) else 6.5)
					var kdir := target_m.global_position - global_position
					kdir.y = 0.0
					kdir = kdir.normalized() if kdir.length_squared() > 0.001 else facing_dir
					if target_m.receive_hit(self, total_q2_dmg, kdir, float(_active_move.get("kb_horiz", 13.5)), float(_active_move.get("kb_vert", 5.8)), float(_active_move.get("hitstun", 0.85)), Color(0.58, 0.95, 1.0), false, false, true, false, 8.0, false):
						on_attack_landed(false, target_m, true)
						hit_q2 = true
						var q2_txt := ("추격 강습! (+%d)" if (body_morph_id != "" or _has_rig_body_morph()) else "공명의 일격! (+%d)") % int(roundf(bonus_dmg))
						VfxHelper.spawn_floating_text(vfx_parent, target_m.global_position + Vector3(0.0, 2.3, 0.0), q2_txt, Color(0.62, 0.96, 1.0), 1.15)
			else:
				hit_q2 = _perform_melee_check(2.4, _active_move["damage"], _active_move["kb_horiz"], _active_move["kb_vert"], _active_move["hitstun"], false, true, Color(0.58, 0.95, 1.0), false, false)
			if hit_q2:
				_attack_hit_done = true
				sonic_mark_target = null
				sonic_mark_timer = 0.0
				active_leesin_mark_timer = 0.0
				active_leesin_mark_target_pos = Vector3.ZERO
				var cx := _get_attack_emit_transform("right_foot").origin
				VfxHelper.spawn_burst(vfx_parent, cx, Color(0.58, 0.95, 1.0), 0.55, 3.8, 0.26)
				VfxHelper.spawn_shockwave_ring(vfx_parent, cx, Color(0.86, 0.98, 1.0), 0.35, 4.0, 0.24)
				SfxHelper.play(vfx_parent, "hit_heavy", -4.5, 1.18)
				_attack_elapsed = windup + active
		return

	var total_hits: int = int(_active_move.get("hits", 1))
	if (_special_mode == "" or _special_mode == "dash_attack") and total_hits > 1:
		while _multi_hit_stage < total_hits and active_progress >= float(_multi_hit_stage) / float(total_hits):
			var is_last := (_multi_hit_stage == total_hits - 1)
			_multi_hit_stage += 1
			_spawn_attack_vfx()
			var m_hit := _perform_move_basic_hit(
				is_last,
				float(_active_move["damage"]),
				float(_active_move["kb_horiz"]) if is_last else 0.55,
				float(_active_move["kb_vert"]) if is_last else 0.0,
				float(_active_move["hitstun"]),
				bool(_active_move["opens_chase"]) if is_last else false,
				_active_move["fx_color"],
				bool(_active_move.get("breaks_guard", false)) if is_last else false,
				bool(_active_move.get("causes_knockdown", false)) if is_last else false,
				bool(_active_move.get("causes_bounce", false)) if is_last else false,
				float(_active_move.get("bounce_vy", 8.0))
			)
			if is_last and not m_hit and bool(_active_move.get("spawns_projectile", false)):
				_spawn_move_projectile()
		return

	if _special_mode.begins_with("mypage_"):
		_handle_mypage_skill_active_frames(windup, active, active_progress)
		return
	if _special_mode.begins_with("morph_") or _special_mode.begins_with("jw_") or _special_mode == "aqua_v_launch":
		_handle_body_morph_active_frames(windup, active, active_progress)
		return

	if _attack_hit_done:
		return
	var req_impact_prog := float(_active_move.get("impact_progress", 0.0))
	if req_impact_prog > 0.0 and active_progress < req_impact_prog:
		return
	_attack_hit_done = true
	if _special_mode == "" or _special_mode == "dash_attack":
		_multi_hit_stage = maxi(_multi_hit_stage, 1)

	if _special_mode == "kaido_bolo_breath":
		var bo := _get_attack_emit_transform("mouth").origin
		var bm := _get_move_hitbox_metrics(_active_move, "kaido_bolo_breath")
		var b_len := float(bm["length"])
		var b_wid := float(bm["half_width"])
		var b_fwd := clampf((bo - global_position).dot(facing_dir), 0.0, b_len * 0.4)
		var b_vis_len := maxf(1.5, b_len - b_fwd)
		var b_rad := b_wid / 1.20
		var b_dmg := 6.2 if is_awakened else 5.6
		VfxHelper.spawn_energy_beam(vfx_parent, bo, facing_dir, b_vis_len, b_rad, Color(1.0, 0.88, 0.35), Color(1.0, 0.28, 0.04), 0.50)
		VfxHelper.spawn_shockwave_ring_exact(vfx_parent, bo + facing_dir * 1.0, Color(1.0, 0.42, 0.08), b_wid * 1.15, 0.28)
		SfxHelper.play(vfx_parent, "hit_heavy", -4.0, 0.72)
		if camera_rig:
			camera_rig.add_shake(0.65 if is_awakened else 0.55)
			camera_rig.add_fov_punch(5.2 if is_awakened else 4.5)
		_perform_line_pierce(b_len, b_wid, b_dmg, 16.5, 4.8, 0.76, Color(1.0, 0.36, 0.06), false, true)
		return

	if _special_mode == "kaido_demolition_gust":
		# Kaido Demolition Gust: launches a compact flying dragon-gust projectile along facing_dir (trimmed 2.2m)!
		var gust_rad := 2.2
		var muzzle_p := global_position + Vector3(0.0, 1.05, 0.0) + facing_dir * 1.4
		VfxHelper.spawn_slash_arc_exact(vfx_parent, muzzle_p, facing_dir, Color(0.28, 0.94, 0.98), 1.8, 0.24, 18.0, "wind_blade")
		VfxHelper.spawn_shockwave_ring_exact(vfx_parent, global_position + Vector3(0.0, 0.16, 0.0) + facing_dir * 1.2, Color(0.68, 0.24, 1.0), 1.7, 0.24)
		SfxHelper.play(vfx_parent, "guard_break", -3.0, 0.78)
		if camera_rig:
			camera_rig.add_shake(0.55)
			camera_rig.add_fov_punch(4.2)
		_spawn_custom_projectile(CombatProjectile.ProjKind.TORNADO_MINI, facing_dir, 21.5, 0.92, float(_active_move.get("damage", 6.2)), 16.5, 6.2, 0.88, true, 0.0, true, 0.0, gust_rad, "kaido_gust", 0.48, false)
		return

	if _special_mode == "naruto_bijuu_beam":
		var origin := _get_attack_emit_transform("mouth").origin
		var nm := _get_move_hitbox_metrics(_active_move, "naruto_bijuu_beam")
		var n_len := float(nm["length"])
		var n_wid := float(nm["half_width"])
		var n_fwd := clampf((origin - global_position).dot(facing_dir), 0.0, n_len * 0.4)
		var n_vis_len := maxf(2.0, n_len - n_fwd)
		VfxHelper.spawn_double_shell_orb(vfx_parent, origin + facing_dir * 0.75, n_wid, Color(0.14, 0.02, 0.10), Color(1.0, 0.42, 0.08), 0.50)
		VfxHelper.spawn_energy_beam(vfx_parent, origin, facing_dir, n_vis_len, n_wid / 1.20, Color(1.0, 0.86, 0.32), Color(0.95, 0.16, 0.08), 0.52)
		VfxHelper.spawn_dragon_twister(vfx_parent, origin + facing_dir * 3.5, n_wid * 1.10, 4.8, Color(1.0, 0.48, 0.08), 0.56)
		VfxHelper.spawn_shockwave_ring_exact(vfx_parent, origin + facing_dir * 1.4, Color(1.0, 0.42, 0.08), n_wid, 0.34)
		SfxHelper.play(vfx_parent, "ko", -3.0, 0.85)
		if camera_rig:
			camera_rig.add_shake(0.90)
			camera_rig.add_fov_punch(6.6)
			camera_rig.trigger_impact_frame(2, Color(1.0, 0.42, 0.08), 0.28)
		_perform_line_pierce(n_len, n_wid, float(_active_move.get("damage", 13.8)), 21.5, 8.2, 1.05, Color(1.0, 0.42, 0.08), true, true, false, 0.0, true, 8.2)
		return

	if _special_mode == "aim_law_shambles":
		# Law ROOM Shambles: deploys persistent ROOM dome (5.2m, 6.5s) + compact 2.1m surgical cut!
		var aim_t: FighterBase = _aim_locked_target if ((_is_aiming() or _aim_was_active) and is_instance_valid(_aim_locked_target) and not _aim_locked_target.is_dead_or_respawning) else null
		var raw_room_c := aim_t.global_position if is_instance_valid(aim_t) else (global_position + facing_dir * 2.2)
		active_law_room_pos = _find_safe_blink_pos(raw_room_c, raw_room_c)
		active_law_room_radius = 5.2
		active_law_room_timer = 6.5
		_law_room_vfx_cd = 0.65
		VfxHelper.spawn_room_dome(vfx_parent, active_law_room_pos, active_law_room_radius, 0.78)
		if is_instance_valid(aim_t):
			var behind_p := _find_safe_blink_pos(aim_t.global_position, aim_t.global_position - aim_t.facing_dir * 1.25)
			global_position = behind_p
			facing_dir = aim_t.global_position - global_position
			facing_dir.y = 0.0
			if facing_dir.length_squared() > 0.01:
				facing_dir = facing_dir.normalized()
			_update_visual_facing()
		else:
			var dash_p := global_position + facing_dir * 2.2
			global_position = _find_safe_blink_pos(dash_p, dash_p)
		var l_raw := 2.1
		var l_off := l_raw * 0.55
		var l_eff := l_raw * 0.72 + 0.5
		var scx := global_position + Vector3(0.0, 1.0, 0.0) + facing_dir * l_off
		VfxHelper.spawn_slash_arc_exact(vfx_parent, scx, facing_dir, Color(0.24, 0.92, 1.0), l_eff, 0.24, 24.0, "wind_blade")
		VfxHelper.spawn_shockwave_ring_exact(vfx_parent, scx * Vector3(1.0, 0.0, 1.0) + Vector3(0.0, 0.16, 0.0), Color(0.24, 0.92, 1.0), l_eff, 0.24)
		SfxHelper.play(vfx_parent, "ukemi", -4.0, 1.48)
		_perform_melee_check(l_raw, float(_active_move.get("damage", 5.2)), 1.2, 1.4, 0.78, false, true, Color(0.24, 0.92, 1.0), false, false)
		return

	if _special_mode == "law_gamma_knife":
		# Law ROOM Gamma Knife: 1:1 5.2m ROOM dome + green internal shockwave + impact frame!
		var lkm := _get_move_hitbox_metrics(_active_move, "law_gamma_knife")
		var target_p := _get_locked_aim_point(float(lkm["aim_default"]))
		var g_rad := float(lkm["eff_radius"])
		VfxHelper.spawn_room_dome(vfx_parent, target_p, g_rad, 0.78)
		VfxHelper.spawn_burst(vfx_parent, target_p + Vector3(0.0, 1.0, 0.0), Color(0.20, 1.0, 0.70), 0.85, g_rad, 0.36)
		VfxHelper.spawn_shockwave_ring_exact(vfx_parent, target_p + Vector3(0.0, 0.18, 0.0), Color(0.20, 1.0, 0.70), g_rad, 0.36)
		VfxHelper.spawn_lightning_bolt(vfx_parent, global_position + Vector3(0.0, 1.0, 0.0), target_p + Vector3(0.0, 1.0, 0.0), Color(0.20, 1.0, 0.70), 7, 0.32)
		SfxHelper.play(vfx_parent, "ko", -4.0, 1.20)
		if camera_rig:
			camera_rig.add_shake(0.84)
			camera_rig.add_fov_punch(6.0)
			camera_rig.trigger_impact_frame(2, Color(0.2, 1.0, 0.7), 0.24)
		_perform_aoe_at(target_p, g_rad, float(_active_move.get("damage", 12.4)), 18.5, 7.4, 0.98, false, Color(0.20, 1.0, 0.70), true, true)
		return

	if _special_mode == "aim_shanks_slash":
		# Shanks Haki Flash Slash: 1:1 calibrated red-black slash wave + Conqueror's Haki lightning!
		var ssm := _get_move_hitbox_metrics(_active_move, "aim_shanks_slash")
		var s_len := float(ssm["length"])
		var s_wid := float(ssm["half_width"])
		var cx := global_position + Vector3(0.0, 1.0, 0.0) + facing_dir * (s_len * 0.36)
		VfxHelper.spawn_slash_arc_exact(vfx_parent, cx, facing_dir, Color(0.96, 0.12, 0.22), s_wid * 1.45, 0.24, -18.0, "lightning_haki")
		VfxHelper.spawn_haki_lightning(vfx_parent, cx, s_wid * 1.45, 6, 0.34)
		VfxHelper.spawn_shockwave_ring_exact(vfx_parent, global_position + Vector3(0.0, 0.16, 0.0) + facing_dir * (s_len * 0.36), Color(0.96, 0.12, 0.22), s_wid, 0.26)
		SfxHelper.play(vfx_parent, "hit_heavy", -4.0, 1.05)
		var shanks_dmg := float(_active_move.get("damage", 5.2))
		_perform_line_pierce(s_len, s_wid, shanks_dmg, 15.0, 4.0, 0.68, Color(0.96, 0.12, 0.22), false, true)
		if not _line_pierce_hit_any:
			_spawn_custom_projectile(CombatProjectile.ProjKind.CYBER_WAVE, facing_dir, 30.0, 1.45, shanks_dmg, 14.0, 3.6, 0.62, false, 0.0, false, 0.0, 0.0, "shanks_haki_slash")
		return

	if _special_mode == "aim_shanks_haki":
		# Shanks Conqueror's Haki Burst: 1:1 3.0m Haki lightning & in-place kneel pressure!
		var hm := _get_move_hitbox_metrics(_active_move, "aim_shanks_haki")
		var h_rad := float(hm["eff_radius"])
		var hc := global_position + Vector3(0.0, 1.0, 0.0)
		VfxHelper.spawn_haki_lightning(vfx_parent, hc, h_rad, 10, 0.48)
		VfxHelper.spawn_shockwave_ring_exact(vfx_parent, global_position + Vector3(0.0, 0.18, 0.0), Color(0.96, 0.10, 0.22), h_rad, 0.34)
		VfxHelper.spawn_burst(vfx_parent, hc, Color(0.92, 0.08, 0.20), 0.75, h_rad, 0.30)
		SfxHelper.play(vfx_parent, "guard_break", -3.0, 0.78)
		if camera_rig:
			camera_rig.add_shake(0.75)
			camera_rig.add_fov_punch(5.5)
		_perform_aoe_at(global_position, h_rad, float(_active_move.get("damage", 5.6)), 0.45, 0.0, 0.86, false, Color(0.92, 0.08, 0.20), true, false)
		return

	if _special_mode == "aim_itachi_fireball":
		# Itachi Fire Style: 1:1 8.2m blazing piercing fireball stream!
		var ifm := _get_move_hitbox_metrics(_active_move, "aim_itachi_fireball")
		var f_len := float(ifm["length"])
		var f_wid := float(ifm["half_width"])
		var fb_pos := global_position + Vector3(0.0, 1.1, 0.0) + facing_dir * 3.0
		VfxHelper.spawn_double_shell_orb(vfx_parent, fb_pos, f_wid * 1.15, Color(1.0, 0.85, 0.25), Color(1.0, 0.24, 0.04), 0.48)
		for step_i in range(1, 5):
			var bp := global_position + facing_dir * minf(float(step_i) * 1.9, f_len - f_wid * 0.4)
			VfxHelper.spawn_burst(vfx_parent, bp + Vector3(0.0, 1.0, 0.0), Color(1.0, 0.34, 0.06), 0.45, f_wid * 1.8, 0.28)
		SfxHelper.play(vfx_parent, "hit_heavy", -4.0, 0.88)
		_perform_line_pierce(f_len, f_wid, float(_active_move.get("damage", 5.4)), 15.0, 4.2, 0.68, Color(1.0, 0.34, 0.08), false, true)
		return

	if _special_mode == "aim_itachi_amaterasu":
		# Itachi Amaterasu: forward surging black-flame projectile (NO instant underfoot teleport!)
		var a_rad := 3.2
		var muzzle_p := global_position + Vector3(0.0, 0.95, 0.0) + facing_dir * 1.1
		VfxHelper.spawn_burst(vfx_parent, muzzle_p, Color(0.95, 0.12, 0.16), 0.36, 2.0, 0.24)
		VfxHelper.spawn_shockwave_ring_exact(vfx_parent, global_position + Vector3(0.0, 0.16, 0.0) + facing_dir * 1.1, Color(0.95, 0.12, 0.16), 2.0, 0.24)
		SfxHelper.play(vfx_parent, "guard_break", -4.0, 0.90)
		if camera_rig:
			camera_rig.add_shake(0.52)
			camera_rig.add_fov_punch(4.0)
		_spawn_custom_projectile(CombatProjectile.ProjKind.FIRE_BALL, facing_dir, 20.5, 1.10, float(_active_move.get("damage", 6.0)), 12.0, 6.2, 0.94, true, 0.0, true, 0.0, a_rad, "amaterasu", 0.52, false)
		return

	if _special_mode == "itachi_susanoo":
		# Itachi Susanoo Totsuka Blade: 1:1 9.5m x 2.15m cross-slash & orb + line pierce!
		var sm := _get_move_hitbox_metrics(_active_move, "itachi_susanoo")
		var s_len := float(sm["length"])
		var s_wid := float(sm["half_width"])
		var scx := global_position + Vector3(0.0, 1.3, 0.0) + facing_dir * (s_len * 0.42)
		VfxHelper.spawn_slash_arc_exact(vfx_parent, scx, facing_dir, Color(1.0, 0.42, 0.08), s_wid * 1.45, 0.32, 34.0, "flame")
		VfxHelper.spawn_slash_arc_exact(vfx_parent, scx, facing_dir, Color(1.0, 0.72, 0.22), s_wid * 1.40, 0.32, -34.0, "flame")
		VfxHelper.spawn_double_shell_orb(vfx_parent, scx, s_wid * 1.25, Color(1.0, 0.90, 0.42), Color(1.0, 0.36, 0.06), 0.58)
		VfxHelper.spawn_shockwave_ring_exact(vfx_parent, scx * Vector3(1.0, 0.0, 1.0) + Vector3(0.0, 0.16, 0.0), Color(1.0, 0.42, 0.08), s_wid * 1.45, 0.34)
		SfxHelper.play(vfx_parent, "ko", -4.0, 0.86)
		if camera_rig:
			camera_rig.add_shake(0.86)
			camera_rig.add_fov_punch(6.2)
			camera_rig.trigger_impact_frame(2, Color(1.0, 0.42, 0.08), 0.26)
		_perform_line_pierce(s_len, s_wid, float(_active_move.get("damage", 12.8)), 21.0, 8.0, 1.0, Color(1.0, 0.42, 0.08), true, true, false, 0.0, true, 8.0)
		return

	if _special_mode == "aim_pain_bansho":
		# Pain Bansho Ten'in: 1:1 5.2m inward shrinking Rinnegan pull ring!
		var pm := _get_move_hitbox_metrics(_active_move, "aim_pain_bansho")
		var center := _get_locked_aim_point(float(pm["aim_default"]))
		var p_rad := float(pm["eff_radius"])
		VfxHelper.spawn_shockwave_ring(vfx_parent, center + Vector3(0.0, 0.7, 0.0), Color(0.68, 0.38, 1.0), p_rad, 0.20, 0.30)
		VfxHelper.spawn_shockwave_ring(vfx_parent, center + Vector3(0.0, 1.1, 0.0), Color(0.84, 0.65, 1.0), p_rad * 0.65, 0.22, 0.24)
		VfxHelper.spawn_burst(vfx_parent, center + Vector3(0.0, 0.9, 0.0), Color(0.68, 0.38, 1.0), 0.45, 3.2, 0.24)
		SfxHelper.play(vfx_parent, "ukemi", -5.0, 0.75)
		for node in get_tree().get_nodes_in_group("fighters").duplicate():
			if node == self or not is_instance_valid(node) or is_allied_with(node):
				continue
			var target := node as FighterBase
			if target == null or target.is_dead_or_respawning:
				continue
			if center.distance_to(target.global_position) <= p_rad:
				var pull_dir := global_position - target.global_position
				pull_dir.y = 0.0
				if pull_dir.length_squared() > 0.01:
					var landed := target.receive_hit(self, float(_active_move.get("damage", 4.8)), pull_dir.normalized(), 12.5, 3.8, 0.68, Color(0.68, 0.38, 1.0), false, false, true)
					if landed:
						on_attack_landed(false, target, true)
		return

	if _special_mode == "aim_pain_shinra":
		# Pain Shinra Tensei: 1:1 4.8m push dome & exact perimeter ring!
		var sm := _get_move_hitbox_metrics(_active_move, "aim_pain_shinra")
		var s_rad := float(sm["eff_radius"])
		var sc := global_position + Vector3(0.0, 1.0, 0.0)
		VfxHelper.spawn_double_shell_orb(vfx_parent, sc, s_rad, Color(1.0, 0.98, 1.0), Color(0.68, 0.38, 1.0), 0.48)
		VfxHelper.spawn_shockwave_ring_exact(vfx_parent, global_position + Vector3(0.0, 0.20, 0.0), Color(0.86, 0.72, 1.0), s_rad, 0.34)
		SfxHelper.play(vfx_parent, "guard_break", -3.0, 0.82)
		if camera_rig:
			camera_rig.add_shake(0.78)
			camera_rig.add_fov_punch(5.5)
		_perform_aoe_at(global_position, s_rad, float(_active_move.get("damage", 6.0)), 23.0, 7.0, 0.94, false, Color(0.78, 0.58, 1.0), true, true)
		return

	if _special_mode == "pain_chibaku":
		# Pain Chibaku Tensei: 1:1 4.8m planetary gravity sphere & ring!
		var cm := _get_move_hitbox_metrics(_active_move, "pain_chibaku")
		var target_p := _get_locked_aim_point(float(cm["aim_default"]))
		var c_rad := float(cm["eff_radius"])
		VfxHelper.spawn_ground_telegraph(vfx_parent, target_p, c_rad, Color(0.68, 0.35, 1.0), 0.36)
		VfxHelper.spawn_double_shell_orb(vfx_parent, target_p + Vector3(0.0, 1.6, 0.0), c_rad, Color(0.10, 0.04, 0.16), Color(0.68, 0.35, 1.0), 0.70)
		VfxHelper.spawn_shockwave_ring_exact(vfx_parent, target_p + Vector3(0.0, 0.18, 0.0), Color(0.68, 0.35, 1.0), c_rad, 0.38)
		SfxHelper.play(vfx_parent, "ko", -4.0, 0.78)
		if camera_rig:
			camera_rig.add_shake(0.88)
			camera_rig.add_fov_punch(6.4)
			camera_rig.trigger_impact_frame(2, Color(0.68, 0.35, 1.0), 0.26)
		_perform_aoe_at(target_p, c_rad, float(_active_move.get("damage", 12.6)), 19.5, 8.5, 1.0, false, Color(0.68, 0.35, 1.0), true, true)
		return

	if _special_mode == "aim_yasuo_q3":
		# LoL Yasuo Q3 Tornado: 1:1 9.0m x 1.75m tornado pierce!
		var ym := _get_move_hitbox_metrics(_active_move, "aim_yasuo_q3")
		var y_len := float(ym["length"])
		var y_wid := float(ym["half_width"])
		VfxHelper.spawn_tornado_vortex(vfx_parent, global_position + Vector3(0.0, 0.1, 0.0), facing_dir, y_len, Color(0.24, 0.92, 1.0), 0.58)
		VfxHelper.spawn_shockwave_ring_exact(vfx_parent, global_position + Vector3(0.0, 0.18, 0.0) + facing_dir * 1.2, Color(0.24, 0.92, 1.0), y_wid, 0.26)
		SfxHelper.play(vfx_parent, "dash", -4.0, 0.85)
		_perform_line_pierce(y_len, y_wid, float(_active_move.get("damage", 4.8)), float(_active_move.get("kb_horiz", 6.5)), float(_active_move.get("kb_vert", 11.8)), float(_active_move.get("hitstun", 0.92)), Color(0.24, 0.92, 1.0), false, true, true)
		return

	if _special_mode == "aim_leesin_e":
		# LoL Lee Sin Tempest / Cripple: 1:1 3.8m cyan-white shockwave (ZERO magma FloorDecal)!
		var lm := _get_move_hitbox_metrics(_active_move, "aim_leesin_e")
		var l_rad := float(lm["eff_radius"])
		var storm_col := Color(0.56, 0.94, 1.0)
		VfxHelper.spawn_shockwave_ring_exact(vfx_parent, global_position + Vector3(0.0, 0.14, 0.0), storm_col, l_rad, 0.30)
		VfxHelper.spawn_shockwave_ring_exact(vfx_parent, global_position + Vector3(0.0, 0.22, 0.0), Color(0.88, 0.98, 1.0), l_rad * 0.78, 0.24)
		for deg_i in 6:
			var bdir := Vector3.RIGHT.rotated(Vector3.UP, deg_to_rad(float(deg_i) * 60.0))
			VfxHelper.spawn_lightning_bolt(vfx_parent, global_position + Vector3(0.0, 0.35, 0.0), global_position + bdir * l_rad + Vector3(0.0, 0.22, 0.0), storm_col, 5, 0.24)
		VfxHelper.spawn_burst(vfx_parent, global_position + Vector3(0.0, 0.5, 0.0), storm_col, 0.65, l_rad, 0.28)
		SfxHelper.play(vfx_parent, "guard_break", -4.0, 1.02)
		if camera_rig:
			camera_rig.add_shake(0.62)
			camera_rig.add_fov_punch(4.5)
		for node in get_tree().get_nodes_in_group("fighters").duplicate():
			if node == self or not is_instance_valid(node) or is_allied_with(node):
				continue
			var target := node as FighterBase
			if target == null or target.is_dead_or_respawning:
				continue
			if global_position.distance_to(target.global_position + Vector3(0.0, 0.8, 0.0)) <= l_rad:
				var kb_dir := target.global_position - global_position
				kb_dir.y = 0.0
				kb_dir = kb_dir.normalized() if kb_dir.length_squared() >= 0.001 else facing_dir
				var landed := target.receive_hit(self, float(_active_move.get("damage", 5.6)), kb_dir, 14.5, 5.6, 0.92, storm_col, true, true, false, false, 8.0, true)
				if landed:
					target.apply_slow(3.0, 0.60)
					on_attack_landed(false, target, false)
		return

	if _special_mode == "leesin_dragon_kick":
		# LoL Lee Sin Dragon's Rage (R): trimmed 2.5m directional roundhouse bowling kick!
		var dk_raw := 2.5
		var dk_off := dk_raw * 0.55
		var dk_eff := dk_raw * 0.72 + 0.5
		var kpos := global_position + Vector3(0.0, 1.0, 0.0) + facing_dir * dk_off
		VfxHelper.spawn_slash_arc_exact(vfx_parent, kpos, facing_dir, Color(1.0, 0.50, 0.10), dk_eff, 0.26, -14.0, "lightning_haki")
		VfxHelper.spawn_haki_lightning(vfx_parent, kpos, dk_eff, 8, 0.40)
		VfxHelper.spawn_shockwave_ring_exact(vfx_parent, kpos * Vector3(1.0, 0.0, 1.0) + Vector3(0.0, 0.16, 0.0), Color(0.60, 0.95, 1.0), dk_eff, 0.30)
		SfxHelper.play(vfx_parent, "ko", -4.0, 1.08)
		if camera_rig:
			camera_rig.add_shake(0.84)
			camera_rig.add_fov_punch(6.2)
			camera_rig.trigger_impact_frame(2, Color(1.0, 0.50, 0.10), 0.26)
		var hit_origin := global_position + Vector3(0.0, 0.9, 0.0) + facing_dir * dk_off
		for node in get_tree().get_nodes_in_group("fighters").duplicate():
			if node == self or not is_instance_valid(node) or is_allied_with(node):
				continue
			var target := node as FighterBase
			if target == null or target.is_dead_or_respawning:
				continue
			var flat_to_t := Vector3(target.global_position.x - global_position.x, 0.0, target.global_position.z - global_position.z)
			var flat_d := flat_to_t.length()
			if flat_d > 0.65 and facing_dir.dot(flat_to_t / flat_d) < 0.25:
				continue
			if hit_origin.distance_to(target.global_position + Vector3(0.0, 0.9, 0.0)) <= dk_eff:
				var kb_dir := flat_to_t.normalized() if flat_to_t.length_squared() >= 0.001 else facing_dir
				var landed := target.receive_hit(self, float(_active_move.get("damage", 12.2)), kb_dir, 27.0, 7.5, 1.0, Color(1.0, 0.50, 0.10), true, true, false, false, 8.0, false)
				if landed:
					target._dragon_kick_bowling_timer = 0.80
					target._dragon_kick_kicker = self
					target._dragon_kick_hit_ids = [target.get_instance_id()]
					on_attack_landed(false, target, false)
		return

	if _special_mode == "aim_zed_q":
		# LoL Zed Living Shadow + Razor Shuriken: deploys persistent Living Shadow (4.5s) + shadow throws mirror shuriken!
		var aim_t_z: FighterBase = _aim_locked_target if ((_is_aiming() or _aim_was_active) and is_instance_valid(_aim_locked_target) and not _aim_locked_target.is_dead_or_respawning) else null
		var raw_sh_p := (aim_t_z.global_position + facing_dir * 1.1) if is_instance_valid(aim_t_z) else (global_position + facing_dir * 3.0)
		active_zed_shadow_pos = _find_safe_blink_pos(global_position, raw_sh_p)
		active_zed_shadow_facing = facing_dir
		if is_instance_valid(aim_t_z):
			var sh_to_t := aim_t_z.global_position - active_zed_shadow_pos
			sh_to_t.y = 0.0
			if sh_to_t.length_squared() > 0.01:
				active_zed_shadow_facing = sh_to_t.normalized()
		active_zed_shadow_timer = 4.5
		active_zed_shadow_attack_timer = 0.28
		_zed_shadow_vfx_cd = 0.0
		for deg in [-12.0, 0.0, 12.0]:
			var d := facing_dir.rotated(Vector3.UP, deg_to_rad(deg))
			_spawn_custom_projectile(CombatProjectile.ProjKind.SHURIKEN, d, 32.0, 0.72, 2.0, 8.5, 2.2, 0.52, false, 2.2, false, 0.0, 0.0, "zed_shuriken")
		# Mirror shuriken from Living Shadow position!
		if projectiles_parent != null:
			var sh_proj := CombatProjectile.new()
			projectiles_parent.add_child(sh_proj)
			sh_proj.global_position = active_zed_shadow_pos + Vector3(0.0, 1.0, 0.0) + active_zed_shadow_facing * 0.45
			sh_proj.setup({
				"kind": CombatProjectile.ProjKind.SHURIKEN,
				"owner": self,
				"hero_acc_id": get_effective_skill_accessory_id(),
				"move_id": "aim_zed_q_mirror",
				"is_awakened": is_awakened,
				"vfx_style": "zed_shuriken",
				"velocity": active_zed_shadow_facing * (32.0 * PROJ_SPEED_SCALE),
				"gravity": 0.0,
				"damage": 1.8,
				"kb_horiz": 4.5,
				"kb_vert": 1.4,
				"hitstun": 0.50,
				"hit_radius": 0.72,
				"is_strong_mp": false,
				"gains_mp": false,
				"homing": 2.0,
				"color": Color(0.92, 0.14, 0.50),
				"lifetime": 1.15,
			})
		VfxHelper.spawn_shadow_clone_rush(vfx_parent, global_position, active_zed_shadow_pos, Color(0.88, 0.14, 0.48))
		VfxHelper.spawn_slash_arc_exact(vfx_parent, global_position + Vector3(0.0, 1.0, 0.0) + facing_dir * 1.1, facing_dir, Color(0.92, 0.14, 0.50), 1.8, 0.20, 12.0, "shadow_cyber")
		SfxHelper.play(vfx_parent, "dash", -6.0, 1.55)
		return

	if _special_mode == "aim_zed_e":
		# LoL Zed Shadow Slash (Z+X): if Living Shadow active, swaps Zed <-> Shadow + twin 2.3m Shadow Slash!
		var zm := _get_move_hitbox_metrics(_active_move, "aim_zed_e")
		var z_rad := float(zm["eff_radius"])
		var had_shadow := (active_zed_shadow_timer > 0.0)
		if had_shadow:
			var my_old := global_position
			var sh_old := active_zed_shadow_pos
			global_position = _find_safe_blink_pos(sh_old, sh_old)
			active_zed_shadow_pos = _find_safe_blink_pos(my_old, my_old)
			var swap_t := _find_nearest_enemy(4.8)
			if is_instance_valid(swap_t):
				var to_sw := swap_t.global_position - global_position
				to_sw.y = 0.0
				if to_sw.length_squared() > 0.01:
					facing_dir = to_sw.normalized()
					_update_visual_facing()
			active_zed_shadow_facing = -facing_dir
			active_zed_shadow_attack_timer = 0.28
			VfxHelper.spawn_shadow_clone_rush(vfx_parent, my_old, global_position, Color(0.92, 0.14, 0.50))
			VfxHelper.spawn_floating_text(vfx_parent, global_position + Vector3(0.0, 2.25, 0.0), "그림자 교대!", Color(0.96, 0.26, 0.62), 1.15)
		var zc := global_position + Vector3(0.0, 1.0, 0.0)
		VfxHelper.spawn_slash_arc_exact(vfx_parent, zc, facing_dir, Color(0.90, 0.14, 0.48), z_rad, 0.22, 18.0, "shadow_cyber")
		VfxHelper.spawn_slash_arc_exact(vfx_parent, zc, -facing_dir, Color(0.16, 0.04, 0.12), z_rad, 0.22, -18.0, "shadow_cyber")
		VfxHelper.spawn_shockwave_ring_exact(vfx_parent, global_position + Vector3(0.0, 0.18, 0.0), Color(0.92, 0.14, 0.50), z_rad, 0.26)
		SfxHelper.play(vfx_parent, "hit_heavy", -5.0, 1.32)
		_perform_aoe_at(global_position, z_rad, float(_active_move.get("damage", 5.6)), 13.5, 4.4, 0.82, false, Color(0.90, 0.14, 0.48), true, true)
		if had_shadow and active_zed_shadow_pos.distance_to(global_position) > 0.8:
			var sc := active_zed_shadow_pos + Vector3(0.0, 1.0, 0.0)
			VfxHelper.spawn_slash_arc_exact(vfx_parent, sc, active_zed_shadow_facing, Color(0.90, 0.14, 0.48), z_rad, 0.22, 18.0, "shadow_cyber")
			VfxHelper.spawn_shockwave_ring_exact(vfx_parent, active_zed_shadow_pos + Vector3(0.0, 0.18, 0.0), Color(0.92, 0.14, 0.50), z_rad, 0.26)
			_perform_aoe_at(active_zed_shadow_pos, z_rad, 3.6, 8.5, 3.2, 0.72, false, Color(0.90, 0.14, 0.48), false, false)
		return

	if _special_mode == "zed_death_mark":
		# LoL Zed Death Mark (R): 1:1 4.2m X-cross shadow detonation!
		var zrm := _get_move_hitbox_metrics(_active_move, "zed_death_mark")
		var zr_rad := float(zrm["eff_radius"])
		var aim_t: FighterBase = _aim_locked_target if ((_is_aiming() or _aim_was_active) and is_instance_valid(_aim_locked_target) and not _aim_locked_target.is_dead_or_respawning) else null
		var target_p := aim_t.global_position if is_instance_valid(aim_t) else _get_locked_aim_point(float(zrm["aim_default"]))
		var right_v := facing_dir.cross(Vector3.UP).normalized()
		VfxHelper.spawn_shadow_clone_rush(vfx_parent, target_p - right_v * 3.0 - facing_dir * 1.4, target_p, Color(0.92, 0.14, 0.50))
		VfxHelper.spawn_shadow_clone_rush(vfx_parent, target_p + right_v * 3.0 - facing_dir * 1.4, target_p, Color(0.14, 0.04, 0.14))
		if is_instance_valid(aim_t):
			var behind_p := _find_safe_blink_pos(aim_t.global_position, aim_t.global_position - aim_t.facing_dir * 1.5)
			global_position = behind_p
			facing_dir = aim_t.global_position - global_position
			facing_dir.y = 0.0
			if facing_dir.length_squared() > 0.01:
				facing_dir = facing_dir.normalized()
			_update_visual_facing()
		var dx := target_p + Vector3(0.0, 1.0, 0.0)
		VfxHelper.spawn_slash_arc_exact(vfx_parent, dx, facing_dir, Color(0.92, 0.14, 0.50), zr_rad, 0.28, 42.0, "shadow_cyber")
		VfxHelper.spawn_slash_arc_exact(vfx_parent, dx, facing_dir, Color(1.0, 0.32, 0.65), zr_rad, 0.28, -42.0, "shadow_cyber")
		VfxHelper.spawn_burst(vfx_parent, dx, Color(0.92, 0.14, 0.50), 0.75, zr_rad, 0.32)
		VfxHelper.spawn_shockwave_ring_exact(vfx_parent, target_p + Vector3(0.0, 0.18, 0.0), Color(0.92, 0.14, 0.50), zr_rad, 0.32)
		SfxHelper.play(vfx_parent, "ko", -4.0, 1.25)
		if camera_rig:
			camera_rig.add_shake(0.84)
			camera_rig.add_fov_punch(6.0)
			camera_rig.trigger_impact_frame(2, Color(0.92, 0.14, 0.50), 0.26)
		_perform_aoe_at(target_p, zr_rad, float(_active_move.get("damage", 12.6)), 19.5, 7.0, 1.0, false, Color(0.92, 0.14, 0.50), true, true)
		return

	if _special_mode == "aim_lux_q":
		# LoL Lux Light Binding (Q): 1:1 9.0m x 1.15m golden light snare beam!
		var qm := _get_move_hitbox_metrics(_active_move, "aim_lux_q")
		var l_len := float(qm["length"])
		var l_wid := float(qm["half_width"])
		var orig := _get_attack_emit_transform().origin
		var fwd_o := clampf((orig - global_position).dot(facing_dir), 0.0, l_len * 0.4)
		var end_p := orig + facing_dir * maxf(1.5, l_len - fwd_o)
		VfxHelper.spawn_light_beam(vfx_parent, orig, end_p, clampf(l_wid * 0.42, 0.34, 0.56), 0.36)
		VfxHelper.spawn_shockwave_ring_exact(vfx_parent, orig + facing_dir * 2.0, Color(1.0, 0.92, 0.35), l_wid, 0.24)
		SfxHelper.play(vfx_parent, "special", -5.0, 1.50)
		_perform_line_pierce(l_len, l_wid, float(_active_move.get("damage", 4.6)), 3.0, 1.2, 1.30, Color(1.0, 0.92, 0.35), false, false, false, 1.3)
		return

	if _special_mode == "aim_lux_e":
		# LoL Lux Lucent Singularity (E): throws visible golden light orb projectile -> 3.6m prismatic AoE!
		var e_rad := 3.6
		var muzzle_p := global_position + Vector3(0.0, 0.95, 0.0) + facing_dir * 1.1
		VfxHelper.spawn_burst(vfx_parent, muzzle_p, Color(1.0, 0.94, 0.42), 0.38, 2.2, 0.24)
		VfxHelper.spawn_shockwave_ring_exact(vfx_parent, global_position + Vector3(0.0, 0.16, 0.0) + facing_dir * 1.1, Color(1.0, 0.95, 0.45), 2.1, 0.24)
		SfxHelper.play(vfx_parent, "guard_break", -4.0, 1.35)
		if camera_rig:
			camera_rig.add_shake(0.50)
			camera_rig.add_fov_punch(4.0)
		_spawn_custom_projectile(CombatProjectile.ProjKind.ESPER_WAVE, facing_dir, 19.5, 1.10, float(_active_move.get("damage", 5.8)), 16.0, 6.4, 0.88, true, 0.0, true, 0.0, e_rad, "lux_singularity", 0.54, false)
		return

	if _special_mode == "lux_final_spark":
		# LoL Lux Final Spark (R): 1:1 14.0m x 2.05m piercing prismatic golden laser cannon!
		var fm := _get_move_hitbox_metrics(_active_move, "lux_final_spark")
		var f_len := float(fm["length"])
		var f_wid := float(fm["half_width"])
		var beam_o := _get_attack_emit_transform().origin
		var b_fwd := clampf((beam_o - global_position).dot(facing_dir), 0.0, f_len * 0.35)
		var b_vis := maxf(2.0, f_len - b_fwd)
		VfxHelper.spawn_final_spark_beam(vfx_parent, beam_o, facing_dir, b_vis, f_wid / 1.07, Color(1.0, 0.95, 0.45), 0.56)
		VfxHelper.spawn_floor_decal(vfx_parent, global_position + facing_dir * (f_len * 0.46), f_wid * 1.45, "light", 2.6)
		VfxHelper.spawn_shockwave_ring_exact(vfx_parent, beam_o + facing_dir * 1.4, Color(1.0, 0.95, 0.45), f_wid * 1.10, 0.32)
		SfxHelper.play(vfx_parent, "ko", -3.0, 1.35)
		if camera_rig:
			camera_rig.add_shake(0.88)
			camera_rig.add_fov_punch(6.5)
			camera_rig.trigger_impact_frame(2, Color(1.0, 0.95, 0.45), 0.28)
		_perform_line_pierce(f_len, f_wid, float(_active_move.get("damage", 13.0)), 22.0, 7.4, 1.0, Color(1.0, 0.95, 0.45), true, true)
		return

	if _special_mode == "aim_magma_meigo":
		# Akainu Meigo: 1:1 8.0m x 1.40m molten magma shader fist!
		var mm := _get_move_hitbox_metrics(_active_move, "aim_magma_meigo")
		var m_len := float(mm["length"])
		var m_wid := float(mm["half_width"])
		var p_origin := _get_attack_emit_transform().origin
		var m_fwd := clampf((p_origin - global_position).dot(facing_dir), 0.0, m_len * 0.4)
		var f_rad := clampf(m_wid * 0.56, 0.55, 0.92)
		VfxHelper.spawn_magma_fist(vfx_parent, p_origin, facing_dir, maxf(1.5, m_len - m_fwd - f_rad), f_rad, 0.44)
		VfxHelper.spawn_shockwave_ring_exact(vfx_parent, p_origin + facing_dir * 1.4, Color(1.0, 0.28, 0.04), m_wid, 0.24)
		SfxHelper.play(vfx_parent, "hit_heavy", -4.0, 0.78)
		_perform_line_pierce(m_len, m_wid, float(_active_move.get("damage", 5.8)), 16.0, 4.2, 0.70, Color(1.0, 0.24, 0.04), false, true)
		return

	if _special_mode == "aim_magma_eruption":
		# Akainu Dai Funka: launches a giant flying molten magma fist projectile (NO instant 9.2m hitscan!)
		var p_origin := _get_attack_emit_transform().origin
		VfxHelper.spawn_magma_fist(vfx_parent, p_origin, facing_dir, 2.2, 0.78, 0.34)
		VfxHelper.spawn_shockwave_ring_exact(vfx_parent, global_position + Vector3(0.0, 0.16, 0.0) + facing_dir * 1.4, Color(1.0, 0.22, 0.03), 2.2, 0.28)
		SfxHelper.play(vfx_parent, "guard_break", -3.0, 0.72)
		if camera_rig:
			camera_rig.add_shake(0.58)
			camera_rig.add_fov_punch(4.5)
		_spawn_custom_projectile(CombatProjectile.ProjKind.FIRE_BALL, facing_dir, 21.0, 1.15, float(_active_move.get("damage", 6.4)), 21.5, 6.8, 0.94, true, 0.0, true, 0.0, 2.6, "magma_eruption", 0.50, false)
		return

	if _special_mode == "aim_ice_partisan":
		# Aokiji Ice Partisan: 5-way fan of crystalline ice spears!
		for deg in [-22.0, -11.0, 0.0, 11.0, 22.0]:
			var d := facing_dir.rotated(Vector3.UP, deg_to_rad(deg))
			_spawn_custom_projectile(CombatProjectile.ProjKind.ICE_SPEAR, d, 30.0, 1.05, 1.8, 9.5, 2.4, 0.50, false, 3.5, false, 0.0, 0.0, "aokiji_ice_partisan")
		VfxHelper.spawn_slash_arc_exact(vfx_parent, global_position + Vector3(0.0, 1.0, 0.0) + facing_dir * 1.4, facing_dir, Color(0.50, 0.95, 1.0), 2.3, 0.22, -16.0, "ice_prism")
		return

	if _special_mode == "ice_age":
		# Aokiji Ice Age: 1:1 5.0m shader ice crystals & spikes!
		var im := _get_move_hitbox_metrics(_active_move, "ice_age")
		var i_rad := float(im["eff_radius"])
		var target_p := _locked_aim_point if _has_locked_aim_point else (get_aim_point(float(im["aim_default"])) if _aim_was_active else global_position)
		VfxHelper.spawn_ice_spikes(vfx_parent, target_p, 14, i_rad, 0.78)
		VfxHelper.spawn_glacier_spikes(vfx_parent, target_p, facing_dir, 5, 0.78)
		SfxHelper.play(vfx_parent, "guard_break", -4.0, 1.45)
		if camera_rig:
			camera_rig.add_shake(0.68)
			camera_rig.add_fov_punch(5.0)
		_perform_aoe_at(target_p, i_rad, float(_active_move.get("damage", 16.0)), 18.0, 2.0, FREEZE_MAX_DURATION, false, Color(0.52, 0.96, 1.0), true, false, FREEZE_MAX_DURATION)
		return

	if _special_mode == "aim_light_yata":
		# Kizaru Yata no Kagami: 2-segment golden zigzag blink + light kick / 1:1 7.6m beam!
		var ym := _get_move_hitbox_metrics(_active_move, "aim_light_yata")
		var y_len := float(ym["length"])
		var y_wid := float(ym["half_width"])
		var aim_t: FighterBase = _aim_locked_target if ((_is_aiming() or _aim_was_active) and is_instance_valid(_aim_locked_target) and not _aim_locked_target.is_dead_or_respawning) else null
		var old_p := global_position
		var dmg_yata := float(_active_move.get("damage", 5.2))
		if is_instance_valid(aim_t):
			var side_v := facing_dir.cross(Vector3.UP).normalized()
			var mid_p := (old_p + aim_t.global_position) * 0.5 + side_v * 2.8 + Vector3(0.0, 1.6, 0.0)
			var dest_p := _find_safe_blink_pos(aim_t.global_position, aim_t.global_position - aim_t.facing_dir * 1.4)
			VfxHelper.spawn_light_beam(vfx_parent, old_p + Vector3(0.0, 1.0, 0.0), mid_p, 0.34, 0.30)
			VfxHelper.spawn_light_beam(vfx_parent, mid_p, dest_p + Vector3(0.0, 1.0, 0.0), 0.34, 0.30)
			global_position = dest_p
			facing_dir = (aim_t.global_position - global_position)
			facing_dir.y = 0.0
			if facing_dir.length_squared() > 0.01:
				facing_dir = facing_dir.normalized()
			_update_visual_facing()
			VfxHelper.spawn_slash_arc_exact(vfx_parent, global_position + Vector3(0.0, 1.0, 0.0) + facing_dir * (2.9 * 0.55), facing_dir, Color(1.0, 0.92, 0.20), 2.9 * 0.72 + 0.5, 0.24, 28.0, "ice_prism")
			SfxHelper.play(vfx_parent, "ukemi", -4.0, 1.55)
			_perform_melee_check(2.9, dmg_yata, 15.5, 4.8, 0.72, false, true, Color(1.0, 0.90, 0.20), false, true)
		else:
			var end_p := old_p + facing_dir * y_len
			VfxHelper.spawn_light_beam(vfx_parent, old_p + Vector3(0.0, 1.0, 0.0), end_p + Vector3(0.0, 1.0, 0.0), clampf(y_wid * 0.42, 0.32, 0.52), 0.28)
			_perform_line_pierce(y_len, y_wid, dmg_yata, 14.0, 3.6, 0.65, Color(1.0, 0.90, 0.20), false, true)
		return

	if _special_mode == "aim_fireball":
		# Ace Hiken (Fire Fist): 1:1 7.6m x 1.35m blazing fire fist beam!
		var am := _get_move_hitbox_metrics(_active_move, "aim_fireball")
		var a_len := float(am["length"])
		var a_wid := float(am["half_width"])
		var p_origin := _get_attack_emit_transform().origin
		var a_fwd := clampf((p_origin - global_position).dot(facing_dir), 0.0, a_len * 0.4)
		for step_i in range(1, 5):
			var bp := global_position + facing_dir * minf(float(step_i) * 1.8, a_len - a_wid * 0.4)
			VfxHelper.spawn_burst(vfx_parent, bp + Vector3(0.0, 1.0, 0.0), Color(1.0, 0.36, 0.06), 0.44, a_wid * 1.6, 0.28)
		VfxHelper.spawn_punch_thrust_exact(vfx_parent, p_origin, facing_dir, Color(1.0, 0.36, 0.06), a_len - a_fwd, a_wid * 0.85, 0.26)
		VfxHelper.spawn_energy_beam(vfx_parent, p_origin, facing_dir, maxf(1.5, a_len - a_fwd), a_wid / 1.20, Color(1.0, 0.85, 0.32), Color(1.0, 0.26, 0.04), 0.30)
		_perform_line_pierce(a_len, a_wid, float(_active_move.get("damage", 5.2)), 14.5, 3.8, 0.64, Color(1.0, 0.38, 0.08), false, true)
		return

	if _special_mode == "flame_emperor":
		# Ace Dai Enkai Entei: 1:1 4.6m Sun Fireball AoE!
		var fem := _get_move_hitbox_metrics(_active_move, "flame_emperor")
		var fe_rad := float(fem["eff_radius"])
		var target_p := _get_locked_aim_point(float(fem["aim_default"]))
		VfxHelper.spawn_energy_dome(vfx_parent, target_p + Vector3(0.0, 1.4, 0.0), fe_rad, Color(1.0, 0.34, 0.05), 0.65)
		VfxHelper.spawn_double_shell_orb(vfx_parent, target_p + Vector3(0.0, 1.4, 0.0), fe_rad, Color(1.0, 0.90, 0.35), Color(1.0, 0.28, 0.04), 0.65)
		VfxHelper.spawn_flame_pillar(vfx_parent, target_p, 7.2, fe_rad, Color(1.0, 0.42, 0.08), 0.55)
		VfxHelper.spawn_floor_decal(vfx_parent, target_p, fe_rad, "magma", 3.5)
		VfxHelper.spawn_shockwave_ring_exact(vfx_parent, target_p + Vector3(0.0, 0.16, 0.0), Color(1.0, 0.68, 0.15), fe_rad, 0.38)
		SfxHelper.play(vfx_parent, "ko", -4.0, 0.92)
		if camera_rig:
			camera_rig.add_shake(0.85)
			camera_rig.add_fov_punch(6.0)
			camera_rig.trigger_impact_frame(2, Color(1.0, 0.36, 0.06), 0.24)
		_perform_aoe_at(target_p, fe_rad, float(_active_move.get("damage", 12.8)), 21.0, 8.5, 1.0, false, Color(1.0, 0.36, 0.06), true, true)
		return

	if _special_mode == "aim_rubber_pistol":
		# Luffy Gum-Gum Pistol: 1:1 8.2m stretching arm calibrated to _perform_line_pierce(8.2, 1.10)!
		var rpm := _get_move_hitbox_metrics(_active_move, "aim_rubber_pistol")
		var r_len := float(rpm["length"])
		var r_wid := float(rpm["half_width"])
		var p_origin := _get_attack_emit_transform().origin
		var r_fwd := clampf((p_origin - global_position).dot(facing_dir), 0.0, r_len * 0.4)
		VfxHelper.spawn_rubber_arm(vfx_parent, p_origin, facing_dir, maxf(1.5, r_len - r_fwd), 0.44, 0.28)
		VfxHelper.spawn_shockwave_ring_exact(vfx_parent, p_origin + facing_dir * 1.1, Color(1.0, 0.26, 0.28), r_wid, 0.20)
		SfxHelper.play(vfx_parent, "dash", -5.0, 1.35)
		_perform_line_pierce(r_len, r_wid, float(_active_move.get("damage", 5.2)), float(_active_move.get("kb_horiz", 3.8)), float(_active_move.get("kb_vert", 1.4)), float(_active_move.get("hitstun", 0.72)), Color(0.96, 0.18, 0.24), false, false)
		return

	if _special_mode == "aim_rubber_bazooka":
		# Luffy Gum-Gum Bazooka: 1:1 6.6m x 1.45m twin fists & Haki burst!
		var rbm := _get_move_hitbox_metrics(_active_move, "aim_rubber_bazooka")
		var rb_len := float(rbm["length"])
		var rb_wid := float(rbm["half_width"])
		var right_v := facing_dir.cross(Vector3.UP).normalized()
		var p_origin := _get_attack_emit_transform().origin
		var rb_fwd := clampf((p_origin - global_position).dot(facing_dir), 0.0, rb_len * 0.4)
		var rb_vis := maxf(1.5, rb_len - rb_fwd)
		VfxHelper.spawn_rubber_arm(vfx_parent, p_origin - right_v * 0.35, facing_dir, rb_vis, 0.48, 0.30)
		VfxHelper.spawn_rubber_arm(vfx_parent, p_origin + right_v * 0.35, facing_dir, rb_vis, 0.48, 0.30)
		VfxHelper.spawn_shockwave_ring_exact(vfx_parent, p_origin + facing_dir * 2.0, Color(1.0, 0.22, 0.24), rb_wid * 1.15, 0.28)
		VfxHelper.spawn_haki_lightning(vfx_parent, p_origin + facing_dir * 2.0, rb_wid * 1.45, 8, 0.40)
		SfxHelper.play(vfx_parent, "guard_break", -4.0, 0.92)
		if camera_rig:
			camera_rig.add_shake(0.65)
			camera_rig.add_fov_punch(5.0)
		_perform_line_pierce(rb_len, rb_wid, float(_active_move.get("damage", 6.2)), float(_active_move.get("kb_horiz", 8.2)), float(_active_move.get("kb_vert", 4.2)), float(_active_move.get("hitstun", 0.90)), Color(0.96, 0.18, 0.24), true, true)
		return

	if _special_mode == "aim_hiraishin":
		# Naruto Flying Raijin: blinks ONLY to Z-locked target; otherwise fires kunai cleanly along facing_dir!
		var aim_t: FighterBase = _aim_locked_target if ((_is_aiming() or _aim_was_active) and is_instance_valid(_aim_locked_target) and not _aim_locked_target.is_dead_or_respawning) else null
		var h_dmg := float(_active_move.get("damage", 5.0))
		if is_instance_valid(aim_t):
			var old_p := global_position
			var behind_p := _find_safe_blink_pos(aim_t.global_position, aim_t.global_position - aim_t.facing_dir * 1.45)
			VfxHelper.spawn_lightning_bolt(vfx_parent, old_p + Vector3(0.0, 1.0, 0.0), behind_p + Vector3(0.0, 1.0, 0.0), Color(1.0, 0.88, 0.22), 6, 0.26)
			global_position = behind_p
			facing_dir = (aim_t.global_position - global_position)
			facing_dir.y = 0.0
			if facing_dir.length_squared() > 0.01:
				facing_dir = facing_dir.normalized()
			_update_visual_facing()
			VfxHelper.spawn_elemental_attack_vfx(vfx_parent, global_position + Vector3(0.0, 0.95, 0.0), facing_dir, "lightning_haki", 2.6 * 1.27 + 0.5, 2.6 * 0.72 + 0.5, Color(1.0, 0.88, 0.22), true, 2.6 * 0.55, 24.0, 0.22)
			SfxHelper.play(vfx_parent, "ukemi", -5.0, 1.35)
			_perform_melee_check(2.6, h_dmg, 8.0, 4.4, 0.68, false, true, Color(1.0, 0.88, 0.22), false, false)
		else:
			_spawn_custom_projectile(CombatProjectile.ProjKind.LIGHT_BOLT, facing_dir, 32.0, 1.05, h_dmg, 9.5, 2.6, 0.58, false, 7.5, false, 0.0, 0.0, "sasuke_chidori")
		return

	if _special_mode == "aim_zoro_pound":
		# Zoro 108 Pound Phoenix: triple emerald intersecting slash waves!
		for deg in [-14.0, 0.0, 14.0]:
			var d := facing_dir.rotated(Vector3.UP, deg_to_rad(deg))
			_spawn_custom_projectile(CombatProjectile.ProjKind.CYBER_WAVE, d, 26.0, 1.25, 2.2, 11.5, 3.6, 0.62, false, 3.0, false, 0.0, 0.0, "zoro_triple_slash")
		VfxHelper.spawn_slash_arc_exact(vfx_parent, global_position + Vector3(0.0, 1.0, 0.0) + facing_dir * 1.4, facing_dir, Color(0.22, 0.94, 0.62), 2.5, 0.22, 14.0, "wind_blade")
		return

	if _special_mode == "aim_zoro_tatsumaki":
		# Zoro Tatsumaki: 1:1 3.4m front vortex pillar (1.4m forward along facing_dir, NO enemy-feet teleport!)
		var tm := _get_move_hitbox_metrics(_active_move, "aim_zoro_tatsumaki")
		var t_rad := float(tm["eff_radius"])
		var pos := global_position + facing_dir * float(tm["center_offset"])
		VfxHelper.spawn_dragon_twister(vfx_parent, pos, t_rad * 0.62, 5.2, Color(0.22, 0.96, 0.62), 0.54)
		VfxHelper.spawn_slash_arc_exact(vfx_parent, pos + Vector3(0.0, 1.0, 0.0), facing_dir, Color(0.22, 0.96, 0.62), t_rad, 0.26, 26.0, "wind_blade")
		VfxHelper.spawn_shockwave_ring_exact(vfx_parent, pos + Vector3(0.0, 0.18, 0.0), Color(0.22, 0.96, 0.62), t_rad, 0.30)
		SfxHelper.play(vfx_parent, "dash", -5.0, 0.78)
		_perform_aoe_at(pos, t_rad, float(_active_move.get("damage", 5.6)), 7.0, 12.2, 0.92, false, Color(0.22, 0.94, 0.62), false, true, 0.0, false, 8.0, true)
		return

	if _special_mode == "aim_shadow_clone":
		# Naruto Shadow Clone Jutsu: 1:1 3.0m AoE + shock ring!
		var scm := _get_move_hitbox_metrics(_active_move, "aim_shadow_clone")
		var sc_rad := float(scm["eff_radius"])
		var target_p := _get_locked_aim_point(float(scm["aim_default"]))
		var right_v := facing_dir.cross(Vector3.UP).normalized()
		VfxHelper.spawn_shadow_clone_rush(vfx_parent, global_position - right_v * 1.6, target_p, Color(1.0, 0.48, 0.12))
		VfxHelper.spawn_shadow_clone_rush(vfx_parent, global_position + right_v * 1.6, target_p, Color(1.0, 0.48, 0.12))
		VfxHelper.spawn_shockwave_ring_exact(vfx_parent, target_p + Vector3(0.0, 0.16, 0.0), Color(1.0, 0.56, 0.14), sc_rad, 0.26)
		SfxHelper.play(vfx_parent, "ukemi", -6.0, 0.95)
		_perform_aoe_at(target_p, sc_rad, float(_active_move.get("damage", 5.0)), 10.5, 4.8, 0.68, false, Color(1.0, 0.56, 0.14), false, false, 0.0, false, 8.0, true)
		return

	if _special_mode == "rasenshuriken":
		# Naruto Wind Style: 1:1 4.6m Rasenshuriken dome & ring!
		var rsm := _get_move_hitbox_metrics(_active_move, "rasenshuriken")
		var rs_rad := float(rsm["eff_radius"])
		var target_p := _get_locked_aim_point(float(rsm["aim_default"]))
		VfxHelper.spawn_lightning_bolt(vfx_parent, global_position + Vector3(0.0, 1.1, 0.0), target_p + Vector3(0.0, 1.1, 0.0), Color(0.45, 0.95, 1.0), 5, 0.22)
		VfxHelper.spawn_rasengan_vortex(vfx_parent, target_p + Vector3(0.0, 1.2, 0.0), minf(rs_rad * 0.65, 3.0), Color(0.92, 0.99, 1.0), Color(0.28, 0.88, 1.0), 0.56)
		VfxHelper.spawn_energy_dome(vfx_parent, target_p + Vector3(0.0, 1.2, 0.0), rs_rad, Color(0.32, 0.90, 1.0), 0.65)
		VfxHelper.spawn_double_shell_orb(vfx_parent, target_p + Vector3(0.0, 1.2, 0.0), rs_rad, Color(0.92, 0.99, 1.0), Color(0.28, 0.88, 1.0), 0.65)
		VfxHelper.spawn_shockwave_ring_exact(vfx_parent, target_p + Vector3(0.0, 0.18, 0.0), Color(0.65, 0.98, 1.0), rs_rad, 0.36)
		SfxHelper.play(vfx_parent, "ko", -4.0, 1.18)
		if camera_rig:
			camera_rig.add_shake(0.85)
			camera_rig.add_fov_punch(6.0)
			camera_rig.trigger_impact_frame(2, Color(0.32, 0.90, 1.0), 0.24)
		_perform_aoe_at(target_p, rs_rad, float(_active_move.get("damage", 12.6)), 18.5, 8.0, 1.0, false, Color(0.32, 0.90, 1.0), true, true, 0.0, true, 8.0)
		return

	if _special_mode == "lightning_kirin":
		# Sasuke Kirin: 1:1 3.8m sky lightning crash!
		var km := _get_move_hitbox_metrics(_active_move, "lightning_kirin")
		var k_rad := float(km["eff_radius"])
		var strike_pos := _get_locked_aim_point(float(km["aim_default"]))
		for offset_x in [-0.7, 0.0, 0.7]:
			VfxHelper.spawn_lightning_bolt(vfx_parent, strike_pos + Vector3(offset_x, 11.0, 0.0), strike_pos + Vector3(offset_x * 0.4, 0.1, 0.0), Color(0.35, 0.88, 1.0), 8, 0.38)
		VfxHelper.spawn_haki_lightning(vfx_parent, strike_pos + Vector3(0.0, 0.9, 0.0), k_rad, 9, 0.42)
		VfxHelper.spawn_shockwave_ring_exact(vfx_parent, strike_pos + Vector3(0.0, 0.16, 0.0), Color(0.35, 0.85, 1.0), k_rad, 0.34)
		if camera_rig:
			camera_rig.add_shake(0.82)
			camera_rig.add_fov_punch(6.0)
			camera_rig.trigger_impact_frame(2, Color(0.35, 0.88, 1.0), 0.24)
		SfxHelper.play(vfx_parent, "guard_break", -4.0, 1.25)
		_perform_aoe_at(strike_pos, k_rad, float(_active_move.get("damage", 12.2)), 17.0, 8.0, 0.95, false, Color(0.35, 0.85, 1.0), true, true)
		return

	if _special_mode == "aim_flame_storm":
		# Ace Fire Pillar: 1:1 2.9m front pillar (2.5m forward along facing_dir, NO enemy-feet teleport!)
		var fsm := _get_move_hitbox_metrics(_active_move, "aim_flame_storm")
		var fs_rad := float(fsm["eff_radius"])
		var p_pos := global_position + facing_dir * float(fsm["center_offset"])
		VfxHelper.spawn_flame_pillar(vfx_parent, p_pos, 6.0, fs_rad, Color(1.0, 0.34, 0.06), 0.52)
		VfxHelper.spawn_shockwave_ring_exact(vfx_parent, p_pos + Vector3(0.0, 0.15, 0.0), Color(1.0, 0.55, 0.12), fs_rad, 0.28)
		_perform_aoe_at(p_pos, fs_rad, float(_active_move.get("damage", 5.6)), 8.0, 11.5, 0.88, false, Color(1.0, 0.35, 0.08), false, true, 0.0, false, 8.0, true)
		return

	if _special_mode == "aim_cyber_laser":
		_spawn_custom_projectile(CombatProjectile.ProjKind.CYBER_WAVE, facing_dir, 22.0, 1.45, float(_active_move.get("damage", 5.8)), 15.5, 3.6, 0.72, true, 0.0, false, 0.0, 0.0, "cyber_plasma_slash", 0.68, false)
		VfxHelper.spawn_slash_arc_exact(vfx_parent, global_position + Vector3(0.0, 1.0, 0.0) + facing_dir * 1.4, facing_dir, Color(0.15, 0.98, 1.0), 2.4, 0.24, 10.0, "shadow_cyber")
		return

	if _special_mode == "aim_gravity_pull":
		var gpm := _get_move_hitbox_metrics(_active_move, "aim_gravity_pull")
		var gp_rad := float(gpm["eff_radius"])
		var center := _get_locked_aim_point(float(gpm["aim_default"]))
		VfxHelper.spawn_shockwave_ring(vfx_parent, center + Vector3(0.0, 0.6, 0.0), Color(0.75, 0.3, 1.0), gp_rad, 0.22, 0.26)
		for node in get_tree().get_nodes_in_group("fighters").duplicate():
			if node == self or not is_instance_valid(node) or is_allied_with(node):
				continue
			var target := node as FighterBase
			if target == null or target.is_dead_or_respawning:
				continue
			if center.distance_to(target.global_position) <= gp_rad:
				var pull_dir := (global_position - target.global_position)
				pull_dir.y = 0.0
				if pull_dir.length_squared() > 0.01:
					target.receive_hit(self, float(_active_move.get("damage", 4.5)), pull_dir.normalized(), 11.5, 3.4, 0.62, Color(0.75, 0.3, 1.0))
					on_attack_landed(false, target, false)
		return

	if _special_mode == "aim_gravity_smash":
		var gsm := _get_move_hitbox_metrics(_active_move, "aim_gravity_smash")
		var gs_rad := float(gsm["eff_radius"])
		var slam_pos := global_position + facing_dir * float(gsm["center_offset"])
		VfxHelper.spawn_double_shell_orb(vfx_parent, slam_pos + Vector3(0.0, 0.6, 0.0), gs_rad, Color(0.95, 0.85, 1.0), Color(0.78, 0.25, 1.0), 0.36)
		VfxHelper.spawn_shockwave_ring_exact(vfx_parent, slam_pos + Vector3(0.0, 0.14, 0.0), Color(0.85, 0.4, 1.0), gs_rad, 0.30)
		if camera_rig:
			camera_rig.add_shake(0.65)
			camera_rig.add_fov_punch(5.0)
		SfxHelper.play(vfx_parent, "guard_break", -5.0, 0.88)
		_perform_aoe_at(slam_pos, gs_rad, float(_active_move["damage"]), float(_active_move["kb_horiz"]), float(_active_move["kb_vert"]), float(_active_move["hitstun"]), false, _active_move["fx_color"], true, true)
		return

	if _special_mode == "cyber_rain":
		# 3-way fan of downward Cyber Waves!
		for deg in [-24.0, 0.0, 24.0]:
			var dir := facing_dir.rotated(Vector3.UP, deg_to_rad(deg))
			dir = (dir + Vector3(0.0, -0.35, 0.0)).normalized()
			_spawn_custom_projectile(CombatProjectile.ProjKind.CYBER_WAVE, dir, 22.0, 1.35, 2.3, 12.0, 3.0, 0.55, false, 0.0, false, 0.0, 0.0, "cyber_plasma_slash")
		return

	if _special_mode == "guard_counter":
		_perform_aoe_at(global_position + Vector3(0.0, 0.9, 0.0), _active_move["radius"], _active_move["damage"], _active_move["kb_horiz"], _active_move["kb_vert"], _active_move["hitstun"], false, _active_move["fx_color"], false, true)
		return

	if _special_mode == "esper_air_drop":
		var drop_pos := global_position + facing_dir * 1.4
		var space_state := get_world_3d().direct_space_state
		if space_state:
			var q := PhysicsRayQueryParameters3D.create(drop_pos + Vector3(0.0, 0.5, 0.0), drop_pos + Vector3(0.0, -18.0, 0.0))
			q.collision_mask = 1
			var res := space_state.intersect_ray(q)
			if not res.is_empty():
				drop_pos = res["position"]
		var drop_rad := float(_active_move.get("radius", 3.5))
		VfxHelper.spawn_burst(vfx_parent, drop_pos + Vector3(0.0, 0.3, 0.0), _active_move["fx_color"], 0.65, drop_rad, 0.32)
		VfxHelper.spawn_shockwave_ring_exact(vfx_parent, drop_pos + Vector3(0.0, 0.12, 0.0), _active_move["fx_color"], drop_rad, 0.30)
		_perform_aoe_at(drop_pos, drop_rad, _active_move["damage"], _active_move["kb_horiz"], _active_move["kb_vert"], _active_move["hitstun"], _active_move["is_strong_mp"], _active_move["fx_color"], false, true, 0.0, bool(_active_move.get("causes_bounce", false)), float(_active_move.get("bounce_vy", 8.0)))
		return

	_spawn_attack_vfx()

	var reach_mult: float = style_cfg["reach_mult"]
	var rad: float = _active_move["radius"] * (reach_mult if _special_mode != "bat_swing" else 1.0)
	var breaks_g: bool = _active_move.get("breaks_guard", false)
	var kd: bool = _active_move.get("causes_knockdown", false) or float(_active_move["kb_horiz"]) >= 15.5
	var c_bounce: bool = bool(_active_move.get("causes_bounce", false))
	var b_vy: float = float(_active_move.get("bounce_vy", 8.0))

	if _active_move.get("spawns_projectile", false):
		if _special_mode == "cyber_slash":
			var cs_hit := _perform_melee_check(float(_active_move.get("radius", 2.9)), float(_active_move.get("damage", 17.5)), float(_active_move.get("kb_horiz", 18.0)), float(_active_move.get("kb_vert", 5.5)), float(_active_move.get("hitstun", 0.88)), false, false, _active_move.get("fx_color", Color.CYAN), true, true, 0.0, c_bounce, b_vy)
			if not cs_hit:
				_spawn_move_projectile()
		elif is_awakened and accessory_id == CharacterStyleData.AccessoryId.OP_KAIDO:
			_spawn_move_projectile()
			_perform_move_basic_hit(true, float(_active_move.get("damage", 4.0)), float(_active_move.get("kb_horiz", 0.55)), float(_active_move.get("kb_vert", 0.0)), float(_active_move.get("hitstun", 0.65)), false, _active_move.get("fx_color", Color.PURPLE), false, false, c_bounce, b_vy)
		elif _special_mode == "":
			var melee_hit := _perform_move_basic_hit(true, _active_move["damage"], _active_move["kb_horiz"], _active_move["kb_vert"], _active_move["hitstun"], _active_move["opens_chase"], _active_move["fx_color"], breaks_g, kd, c_bounce, b_vy)
			if not melee_hit:
				_spawn_move_projectile()
		else:
			_spawn_move_projectile()
		return

	# Standard basic / dash / air / bat melee hit
	var landed := _perform_move_basic_hit(
		true,
		_active_move["damage"],
		_active_move["kb_horiz"],
		_active_move["kb_vert"],
		_active_move["hitstun"],
		_active_move["opens_chase"],
		_active_move["fx_color"],
		breaks_g,
		kd,
		c_bounce,
		b_vy
	)

	if _special_mode == "bat_swing" and landed:
		held_item_durability -= 1
		if held_item_durability <= 0:
			held_item_type = -1
			_rebuild_held_item_visual()
		stats_changed.emit()

func _find_enemy_inside_law_room() -> FighterBase:
	if active_law_room_timer <= 0.0:
		return null
	var best: FighterBase = null
	var best_d := INF
	for node in get_tree().get_nodes_in_group("fighters"):
		if node == self or not is_instance_valid(node) or is_allied_with(node):
			continue
		var tf := node as FighterBase
		if tf == null or tf.is_dead_or_respawning:
			continue
		if tf.global_position.distance_to(active_law_room_pos) <= active_law_room_radius:
			var d := tf.global_position.distance_to(global_position)
			if d < best_d:
				best_d = d
				best = tf
	return best

func _perform_move_basic_hit(
	is_last: bool,
	dmg: float,
	kbh: float,
	kbv: float,
	stun: float,
	opens_ch: bool,
	col: Color,
	breaks_g: bool = false,
	kd: bool = false,
	c_bounce: bool = false,
	b_vy: float = 8.0
) -> bool:
	# Zed C3 cross-cut shadow step flanks behind close enemy before striking!
	if bool(_active_move.get("zed_c3_shadow_step", false)) and _multi_hit_stage <= 1:
		var z_step_t := _find_nearest_enemy(2.35)
		if is_instance_valid(z_step_t) and not z_step_t.is_dead_or_respawning:
			var to_zt := z_step_t.global_position - global_position
			to_zt.y = 0.0
			if to_zt.length() <= 2.35 and (to_zt.length() < 0.45 or facing_dir.dot(to_zt.normalized()) > 0.20):
				var pre_yaw := atan2(facing_dir.x, facing_dir.z)
				if is_instance_valid(vfx_parent):
					VfxHelper.spawn_afterimage(vfx_parent, global_position + Vector3(0.0, 0.85, 0.0), 0.34, 1.55, Color(0.92, 0.14, 0.50), pre_yaw, 0.42)
				var behind_z := _find_safe_blink_pos(z_step_t.global_position, z_step_t.global_position - z_step_t.facing_dir * 1.15)
				global_position = behind_z
				var face_z := z_step_t.global_position - global_position
				face_z.y = 0.0
				if face_z.length_squared() > 0.001:
					facing_dir = face_z.normalized()
					_update_visual_facing()

	var hit_any := false
	var gm := _get_move_hitbox_metrics(_active_move, _special_mode)
	var is_str := (str(gm.get("shape", "")) == "line" and str(_active_move.get("hitbox_shape", "")) == "line_stretch")
	if is_str:
		_perform_line_pierce(float(gm["length"]), float(gm["half_width"]), dmg, kbh, kbv, stun, col, breaks_g, kd, opens_ch, 0.0, c_bounce, b_vy)
		hit_any = _line_pierce_hit_any
	elif _active_move.has("melee_reach"):
		hit_any = _perform_melee_check_origin(
			global_position,
			facing_dir,
			float(gm["center_offset"]),
			float(gm["eff_radius"]),
			float(gm.get("arc_dot", 0.22)),
			dmg,
			kbh,
			kbv,
			stun,
			bool(_active_move.get("is_strong_mp", false)),
			opens_ch,
			col,
			breaks_g,
			kd,
			0.0,
			c_bounce,
			b_vy,
			false,
			float(gm.get("half_width", 0.62)),
			float(gm.get("reach_len", 1.95))
		)
	else:
		var reach_mult: float = 1.0 if _special_mode == "bat_swing" else float(style_cfg.get("reach_mult", 1.0))
		var rad: float = float(_active_move.get("radius", 2.1)) * reach_mult
		hit_any = _perform_melee_check(rad, dmg, kbh, kbv, stun, bool(_active_move.get("is_strong_mp", false)), opens_ch, col, breaks_g, kd, 0.0, c_bounce, b_vy)

	var eff_acc := get_effective_skill_accessory_id()
	# Zed Living Shadow mirror hit from persistent shadow!
	if eff_acc == CharacterStyleData.AccessoryId.LOL_ZED and active_zed_shadow_timer > 0.0 and _special_mode in ["", "dash_attack"]:
		active_zed_shadow_attack_timer = 0.28
		if is_instance_valid(vfx_parent):
			VfxHelper.spawn_slash_arc_exact(vfx_parent, active_zed_shadow_pos + Vector3(0.0, 0.95, 0.0) + active_zed_shadow_facing * 0.72, active_zed_shadow_facing, Color(0.90, 0.14, 0.48), 1.05, 0.20, 18.0, "shadow_cyber")
		var sh_hit := _perform_melee_check_origin(
			active_zed_shadow_pos,
			active_zed_shadow_facing,
			0.72,
			1.05,
			0.10,
			dmg * 0.65,
			kbh if kd else minf(kbh, 0.65),
			kbv * 0.75,
			stun * 0.85,
			false,
			false,
			Color(0.90, 0.14, 0.48),
			false,
			false,
			0.0,
			false,
			8.0,
			false
		)
		if sh_hit:
			hit_any = true

	# Law persistent ROOM Amputate ranged cut when pressing X inside dome!
	if eff_acc == CharacterStyleData.AccessoryId.OP_LAW and active_law_room_timer > 0.0 and is_last and str(_active_move.get("id", "")) in ["x1", "x2", "x3", "cx_branch"]:
		var r_tgt := _find_enemy_inside_law_room()
		if is_instance_valid(r_tgt) and global_position.distance_to(r_tgt.global_position) > 2.25:
			var cut_pos := r_tgt.global_position + Vector3(0.0, 0.95, 0.0)
			var cut_dir := (r_tgt.global_position - global_position)
			cut_dir.y = 0.0
			cut_dir = cut_dir.normalized() if cut_dir.length_squared() > 0.001 else facing_dir
			if is_instance_valid(vfx_parent):
				VfxHelper.spawn_slash_arc_exact(vfx_parent, cut_pos, cut_dir, Color(0.24, 0.92, 1.0), 1.45, 0.24, 22.0, "wind_blade")
				VfxHelper.spawn_shockwave_ring_exact(vfx_parent, r_tgt.global_position + Vector3(0.0, 0.16, 0.0), Color(0.24, 0.92, 1.0), 1.45, 0.24)
			var r_landed := r_tgt.receive_hit(self, dmg, cut_dir, kbh, kbv, stun, col, breaks_g, kd, opens_ch, c_bounce, b_vy, true)
			if r_landed:
				on_attack_landed(true, r_tgt, opens_ch)
				hit_any = true

	return hit_any

const SPECIAL_HITBOX_SPECS := {
	"flame_emperor": {"shape": "aoe", "radius": 3.9, "center_mode": "aim", "aim_default": 5.5},
	"rasenshuriken": {"shape": "aoe", "radius": 4.6, "center_mode": "aim", "aim_default": 6.0},
	"lightning_kirin": {"shape": "aoe", "radius": 3.8, "center_mode": "aim", "aim_default": 5.5},
	"magma_meteor_rain": {"shape": "aoe", "radius": 4.5, "center_mode": "aim", "aim_default": 4.8},
	"kaido_demolition_gust": {"shape": "melee", "radius": 2.2},
	"ice_age": {"shape": "aoe", "radius": 4.0, "center_mode": "aim", "aim_default": 3.6},
	"light_yasakani": {"shape": "aoe", "radius": 4.2, "center_mode": "aim", "aim_default": 5.5},
	"aim_flame_storm": {"shape": "aoe", "radius": 2.9, "center_mode": "front", "front_offset": 2.5},
	"aim_zoro_tatsumaki": {"shape": "aoe", "radius": 3.4, "center_mode": "front", "front_offset": 1.4},
	"aim_shadow_clone": {"shape": "aoe", "radius": 3.0, "center_mode": "aim", "aim_default": 5.0},
	"aim_gravity_smash": {"shape": "aoe", "radius": 4.2, "center_mode": "front", "front_offset": 1.8},
	"aim_gravity_pull": {"shape": "aoe", "radius": 4.6, "center_mode": "aim", "aim_default": 4.2},
	"law_gamma_knife": {"shape": "aoe", "radius": 3.3, "center_mode": "aim", "aim_default": 4.8},
	"aim_itachi_amaterasu": {"shape": "melee", "radius": 3.2},
	"pain_chibaku": {"shape": "aoe", "radius": 4.8, "center_mode": "aim", "aim_default": 5.8},
	"aim_pain_bansho": {"shape": "aoe", "radius": 5.2, "center_mode": "aim", "aim_default": 5.5},
	"aim_pain_shinra": {"shape": "aoe", "radius": 4.8, "center_mode": "self"},
	"aim_shanks_haki": {"shape": "aoe", "radius": 3.0, "center_mode": "self"},
	"aim_leesin_e": {"shape": "aoe", "radius": 2.5, "center_mode": "self"},
	"aim_zed_e": {"shape": "aoe", "radius": 2.3, "center_mode": "self"},
	"aim_lux_e": {"shape": "melee", "radius": 3.6},
	"zed_death_mark": {"shape": "aoe", "radius": 2.8, "center_mode": "aim", "aim_default": 5.5},
	"kaido_thunder_bagua": {"shape": "aoe", "radius": 3.0, "center_mode": "self"},
	"kaido_flaming_dragon": {"shape": "aoe", "radius": 3.1, "center_mode": "front", "front_offset": 0.9},
	"hammer_cyclone": {"shape": "aoe", "radius": 3.1, "center_mode": "self"},
	"flame_eruption": {"shape": "aoe", "radius": 2.35, "center_mode": "front", "front_offset": 1.6},
	"flame_meteor": {"shape": "aoe", "radius": 3.8, "center_mode": "self"},
	"guard_counter": {"shape": "aoe", "radius": 2.94, "center_mode": "self"},
	"kaido_bolo_breath": {"shape": "line", "length": 7.2, "width": 1.05, "awk_length": 9.6, "awk_width": 1.25},
	"naruto_bijuu_beam": {"shape": "line", "length": 12.5, "width": 2.05},
	"aim_shanks_slash": {"shape": "line", "length": 4.8, "width": 0.98},
	"aim_itachi_fireball": {"shape": "line", "length": 8.2, "width": 1.45},
	"itachi_susanoo": {"shape": "line", "length": 9.5, "width": 2.15},
	"aim_yasuo_q3": {"shape": "line", "length": 9.0, "width": 1.75},
	"aim_lux_q": {"shape": "line", "length": 9.0, "width": 1.15},
	"lux_final_spark": {"shape": "line", "length": 14.0, "width": 2.05},
	"aim_magma_meigo": {"shape": "line", "length": 8.0, "width": 1.40},
	"aim_magma_eruption": {"shape": "melee", "radius": 2.6},
	"aim_light_yata": {"shape": "line", "length": 7.6, "width": 1.15},
	"aim_fireball": {"shape": "line", "length": 7.2, "width": 1.15},
	"aim_rubber_pistol": {"shape": "line", "length": 5.4, "width": 0.72},
	"aim_rubber_bazooka": {"shape": "line", "length": 3.6, "width": 0.92},
	"leesin_dragon_kick": {"shape": "melee", "radius": 2.5},
	"rubber_gatling": {"shape": "line", "length": 3.85, "width": 0.72},
	"aim_chidori": {"shape": "melee", "radius": 2.5},
	"zoro_sanzen_sekai": {"shape": "melee", "radius": 3.4},
	"aim_rasengan": {"shape": "melee", "radius": 2.5},
	"aim_ice_time": {"shape": "melee", "radius": 2.5},
	"aim_light_sword": {"shape": "melee", "radius": 2.5},
	"aim_law_radio": {"shape": "melee", "radius": 1.9},
	"aim_law_shambles": {"shape": "melee", "radius": 2.1},
	"shanks_kamusari": {"shape": "melee", "radius": 2.6},
	"aim_yasuo_e": {"shape": "melee", "radius": 2.5},
	"yasuo_last_breath": {"shape": "melee", "radius": 3.6},
	"aim_hiraishin": {"shape": "melee", "radius": 2.6},
	"flame_rush": {"shape": "melee", "radius": 2.45},
	"cyber_phantom": {"shape": "melee", "radius": 2.8},
	"cyber_slash": {"shape": "melee", "radius": 2.9},
	"kaido_ragnaraku": {"shape": "melee", "radius": 3.4},
	"awk_cyber_orbital": {"shape": "line", "length": 10.5, "width": 1.65},
	"awk_cyber_dimension": {"shape": "melee", "radius": 4.0},
	"awk_cyber_overdrive_dash": {"shape": "melee", "radius": 3.5},
	"awk_gravity_blackhole": {"shape": "aoe", "radius": 5.8, "center_mode": "aim", "aim_default": 5.2},
	"awk_gravity_earthshatter": {"shape": "aoe", "radius": 4.4, "center_mode": "front", "front_offset": 2.0},
	"awk_gravity_meteor_impact": {"shape": "aoe", "radius": 5.4, "center_mode": "aim", "aim_default": 5.5},
	"awk_gravity_vortex_spin": {"shape": "aoe", "radius": 3.6, "center_mode": "self"},
	"awk_gravity_nebula_drop": {"shape": "aoe", "radius": 4.8, "center_mode": "self"},
	"awk_yasuo_crimson_tornado": {"shape": "line", "length": 10.8, "width": 2.00},
	"awk_yasuo_gale_twin": {"shape": "melee", "radius": 3.5},
	"awk_yasuo_nightbringer_r": {"shape": "melee", "radius": 4.0},
	"awk_yasuo_hellfire_dash": {"shape": "melee", "radius": 3.6},
	"awk_yasuo_sky_rend": {"shape": "aoe", "radius": 4.6, "center_mode": "self"},
	"awk_leesin_thunder_resonate": {"shape": "aoe", "radius": 4.4, "center_mode": "self"},
	"awk_leesin_storm_rage": {"shape": "melee", "radius": 4.2},
	"awk_leesin_dragon_rush": {"shape": "melee", "radius": 3.7},
	"awk_leesin_thunder_drop": {"shape": "aoe", "radius": 4.6, "center_mode": "self"},
	"awk_zed_shadow_cross": {"shape": "aoe", "radius": 4.2, "center_mode": "self"},
	"awk_zed_galaxy_mark": {"shape": "aoe", "radius": 4.8, "center_mode": "aim", "aim_default": 5.5},
	"awk_zed_nebula_dash": {"shape": "melee", "radius": 3.6},
	"awk_zed_cosmic_drop": {"shape": "aoe", "radius": 4.5, "center_mode": "self"},
	"awk_lux_cosmic_bind": {"shape": "line", "length": 11.0, "width": 1.45},
	"awk_lux_singularity": {"shape": "melee", "radius": 4.6},
	"awk_lux_super_spark": {"shape": "line", "length": 16.5, "width": 2.55},
	"awk_lux_prism_rush": {"shape": "melee", "radius": 3.7},
	"awk_lux_starlight_drop": {"shape": "aoe", "radius": 4.8, "center_mode": "self"},
}

func _resolve_move_vfx_element(move: Dictionary, mode_override: String = "") -> String:
	var m_tag := "%s_%s_%s" % [
		str(move.get("id", "")),
		str(move.get("acc_vfx_tag", "")),
		mode_override if mode_override != "" else str(move.get("special_mode", ""))
	]
	var elem_acc := int(move.get("source_accessory_id", get_effective_skill_accessory_id()))
	return VfxHelper.resolve_accessory_element(elem_acc, is_awakened, awakening_stage, m_tag)

## Single Source of Truth returning unified hitbox + VFX geometry metrics for any move.
func _get_move_hitbox_metrics(move: Dictionary, mode_override: String = "") -> Dictionary:
	var mode := mode_override if mode_override != "" else str(move.get("special_mode", _special_mode))
	var spec: Dictionary = SPECIAL_HITBOX_SPECS.get(mode, {})
	var shape := str(spec.get("shape", "melee"))
	if spec.is_empty():
		if bool(move.get("awakened_skill", false)):
			var awk_shape := str(move.get("shape", move.get("hitbox_shape", "melee")))
			var awk_slot := str(move.get("awakened_slot", move.get("slot", "")))
			if awk_shape == "line":
				var al_len := float(move.get("line_length", move.get("length", maxf(7.5, float(move.get("radius", 3.2)) * 2.5))))
				var al_wid := float(move.get("line_width", move.get("width", maxf(1.3, float(move.get("radius", 3.2)) * 0.45))))
				if al_len <= 0.1:
					al_len = maxf(7.5, float(move.get("radius", 3.2)) * 2.5)
				if al_wid <= 0.1:
					al_wid = maxf(1.3, float(move.get("radius", 3.2)) * 0.45)
				return {
					"shape": "line",
					"raw_radius": al_wid,
					"center_offset": al_len * 0.5,
					"eff_radius": al_wid,
					"reach_len": al_len,
					"half_width": al_wid,
					"length": al_len,
					"aim_default": 0.0,
					"center_mode": "front",
				}
			elif awk_shape == "aoe":
				var aa_rad := float(move.get("aoe_radius", move.get("radius", 4.0)))
				if aa_rad <= 0.1:
					aa_rad = float(move.get("radius", 4.0))
				var aa_aim := float(move.get("aim_default", 5.0))
				var default_cm := "self" if (awk_slot == "j_x" or aa_aim <= 0.5) else ("front" if awk_slot == "a_b" else "aim")
				var aa_cm := str(move.get("center_mode", default_cm))
				var aa_off := float(move.get("front_offset", clampf(aa_aim * 0.45, 1.8, 2.4) if aa_cm == "front" else 0.0))
				return {
					"shape": "aoe",
					"raw_radius": aa_rad,
					"center_offset": aa_off,
					"eff_radius": aa_rad,
					"reach_len": aa_off + aa_rad,
					"half_width": aa_rad,
					"length": aa_rad * 2.0,
					"aim_default": aa_aim,
					"center_mode": aa_cm,
				}
		if str(move.get("hitbox_shape", "")) == "line_stretch" and move.has("melee_reach"):
			var sl_len := float(move.get("melee_reach", 3.2))
			var sl_wid := float(move.get("melee_line_width", 0.68))
			return {
				"shape": "line",
				"raw_radius": sl_wid,
				"center_offset": sl_len * 0.5,
				"eff_radius": sl_wid,
				"reach_len": sl_len,
				"half_width": sl_wid,
				"length": sl_len,
				"aim_default": 0.0,
				"center_mode": "front",
				"arc_dot": 0.35,
			}
		if move.has("melee_reach"):
			var mr := float(move.get("melee_reach", 1.90))
			var has_explicit_w := move.has("melee_width")
			var mw := float(move.get("melee_width", clampf(mr * 0.30, 0.52, 0.68)))
			var ma := float(move.get("melee_arc_dot", 0.22))
			var eff_r := mw if has_explicit_w else maxf(mw, mr * 0.38)
			var c_off := maxf(0.28, mr - eff_r)
			return {
				"shape": "melee",
				"raw_radius": mr,
				"center_offset": c_off,
				"eff_radius": eff_r,
				"reach_len": mr,
				"half_width": mw,
				"length": mr,
				"aim_default": 0.0,
				"center_mode": "front",
				"arc_dot": ma,
			}
		var reach_mult := 1.0 if mode == "bat_swing" else float(style_cfg.get("reach_mult", 1.0))
		var raw_rad := float(move.get("radius", 2.2)) * reach_mult
		var c_off := raw_rad * 0.55
		var eff_rad := raw_rad * 0.72 + 0.5
		return {
			"shape": "melee",
			"raw_radius": raw_rad,
			"center_offset": c_off,
			"eff_radius": eff_rad,
			"reach_len": c_off + eff_rad,
			"half_width": eff_rad,
			"length": c_off + eff_rad,
			"aim_default": 0.0,
			"center_mode": "front",
			"arc_dot": -0.20,
		}

	if shape == "line":
		var l_len := float(spec.get("awk_length" if is_awakened and spec.has("awk_length") else "length", 8.0))
		var l_wid := float(spec.get("awk_width" if is_awakened and spec.has("awk_width") else "width", 1.5))
		return {
			"shape": "line",
			"raw_radius": l_wid,
			"center_offset": l_len * 0.5,
			"eff_radius": l_wid,
			"reach_len": l_len,
			"half_width": l_wid,
			"length": l_len,
			"aim_default": 0.0,
			"center_mode": "front",
		}

	if shape == "aoe":
		var a_rad := float(spec.get("radius", float(move.get("radius", 3.5))))
		if move.has("radius") and mode in ["flame_meteor", "guard_counter", "aim_gravity_smash"]:
			a_rad = float(move.get("radius", a_rad))
		var c_mode := str(spec.get("center_mode", "self"))
		var f_off := float(spec.get("front_offset", 0.0))
		return {
			"shape": "aoe",
			"raw_radius": a_rad,
			"center_offset": f_off,
			"eff_radius": a_rad,
			"reach_len": f_off + a_rad,
			"half_width": a_rad,
			"length": a_rad * 2.0,
			"aim_default": float(spec.get("aim_default", 5.0)),
			"center_mode": c_mode,
		}

	var m_rad := float(spec.get("radius", float(move.get("radius", 2.8))))
	if mode in ["kaido_ragnaraku"] and move.has("radius"):
		m_rad = float(move.get("radius", m_rad))
	var mc_off := m_rad * 0.55
	var meff := m_rad * 0.72 + 0.5
	return {
		"shape": "melee",
		"raw_radius": m_rad,
		"center_offset": mc_off,
		"eff_radius": meff,
		"reach_len": mc_off + meff,
		"half_width": meff,
		"length": mc_off + meff,
		"aim_default": 0.0,
		"center_mode": "front",
	}

func _is_martial_diet_basic_move(mv: Dictionary, sp_mode: String) -> bool:
	if body_morph_id != BODY_MORPH.BODY_BALANCED and body_morph_id != BODY_MORPH.BODY_AGILE and body_morph_id != BODY_MORPH.BODY_HEAVY:
		return false
	if body_weapon_id != BODY_MORPH.WEAPON_BARE and body_weapon_id != BODY_MORPH.WEAPON_GLOVES:
		return false
	if bool(mv.get("is_special_skill", false)) or bool(mv.get("awakened_skill", false)):
		return false
	var mid := str(mv.get("id", ""))
	if mid in ["morph_bal_charge_bounce", "morph_agile_charge_launch"]:
		return false
	return sp_mode == "" or sp_mode in ["dash_attack", "brawler_air_c", "agile_air_chain", "air_dive"]

func _spawn_attack_vfx() -> void:
	var move_id: String = str(_active_move.get("id", ""))
	var base_col: Color = _active_move.get("fx_color", Color.WHITE)
	var acc_col: Color = accessory_cfg.get("color", base_col)
	var col: Color = base_col.lerp(acc_col, 0.55)
	var elem_id := _resolve_move_vfx_element(_active_move, _special_mode)
	var vfx_ctrl := _get_hit_state_vfx_controller()
	var sp_req_prog := float(_active_move.get("impact_progress", 0.0))
	if sp_req_prog <= 0.0 and vfx_ctrl and vfx_ctrl.has_method("spawn_archetype_special_vfx") and (_special_mode.begins_with("morph_") or _special_mode.begins_with("jw_")):
		var sp_col := Color(0.88, 0.72, 0.44) if _special_mode == "morph_agile_sand_kick" else (Color(0.24, 0.90, 1.0) if _special_mode == "morph_agile_zxc" else col)
		vfx_ctrl.call("spawn_archetype_special_vfx", _special_mode, global_position, facing_dir, sp_col)
	var m := _get_move_hitbox_metrics(_active_move, _special_mode)
	var reach_len := float(m["reach_len"])
	var eff_rad := float(m["eff_radius"])
	var center_off := float(m["center_offset"])
	var waist_pos := global_position + Vector3(0.0, 0.95, 0.0)
	var is_heavy := (
		bool(_active_move.get("breaks_guard", false))
		or bool(_active_move.get("causes_knockdown", false))
		or move_id in ["c4", "c5", "x1", "x2", "d_x", "air_x", "charge_break"]
	)

	var tilt := 12.0
	var dur := 0.22 if is_heavy else 0.18
	if move_id in ["x1", "x2", "charge_break"]:
		tilt = 82.0
		dur = 0.25
	elif move_id in ["c2", "d_c", "d_x"]:
		tilt = -22.0
	elif move_id in ["c3", "c4", "c_chase"]:
		tilt = 18.0
	elif move_id in ["air_c", "air_x", "x_chase", "x_chase_1", "x_chase_2"]:
		tilt = 48.0

	if _is_martial_diet_basic_move(_active_move, _special_mode):
		# #10 Phase 2: Real Skeleton3D bone-tracked BladeTrail3D ribbons hug the moving limb 1:1!
		# Removed redundant floating hardcoded-offset spawn_martial_limb_whip & empty-air rising vortex.
		var diet_ms := str(_active_move.get("motion_style", ""))
		var is_heavy_pound := (diet_ms in ["heavy_ground_pound", "heavy_two_hand_overhead", "heavy_quake_burst"] or _special_mode in ["morph_heavy_zx_pound", "morph_heavy_zxc"])
		if is_heavy:
			if not is_heavy_pound and is_on_floor():
				VfxHelper.spawn_foot_dust(vfx_parent, global_position + Vector3(0.0, 0.08, 0.0), Color(0.90, 0.86, 0.78))
			SfxHelper.play(vfx_parent, "ground_bounce" if is_heavy_pound else "dash", -7.0 if is_heavy_pound else -11.0, 0.82 if is_heavy_pound else 0.96)
		else:
			SfxHelper.play(vfx_parent, "dash", -14.0, 1.38 if move_id == "c2" else 1.25)
		return

	# Unified 6-element multi-layer attack VFX calibrated 1:1 to exact _perform_melee_check bounds
	VfxHelper.spawn_elemental_attack_vfx(
		vfx_parent,
		waist_pos,
		facing_dir,
		elem_id,
		reach_len,
		eff_rad,
		col,
		is_heavy,
		center_off,
		tilt,
		dur
	)

	# Bespoke character accent kept strictly inside exact reach_len!
	if body_morph_id == "" and not _has_rig_body_morph() and accessory_id == CharacterStyleData.AccessoryId.RUBBER_FIST and move_id in ["c1", "c2", "c3", "c4", "c5", "x1", "x2", "x3", "d_c", "d_x", "charge_break"]:
		var r_limb := str(_active_move.get("rubber_limb", "right_arm"))
		var r_sock := "right_foot" if r_limb == "right_leg" else ("left_hand" if r_limb == "left_arm" else "right_hand")
		var emit_pos := _get_attack_emit_transform(r_sock).origin
		var fwd_off := clampf((emit_pos - global_position).dot(facing_dir), 0.0, reach_len * 0.5)
		var arm_thick := clampf(eff_rad * (0.48 if bool(_active_move.get("gear3_inflate", false)) else 0.34), 0.24, 0.44)
		VfxHelper.spawn_rubber_arm(vfx_parent, emit_pos, facing_dir, maxf(0.9, reach_len - fwd_off), arm_thick, dur)

	# #10 Phase 2: Bone-tracked BladeTrail3D owns launch/axe arcs; ground slam locks strictly to exact limb floor spot!
	var vfx_ms := str(_active_move.get("motion_style", ""))
	if vfx_ms == "aqua_rising_launch" or vfx_ms == "sky_upper_launch" or vfx_ms == "sky_kick_launch":
		if camera_rig:
			camera_rig.add_shake(0.32)
			camera_rig.add_fov_punch(2.8)
	elif vfx_ms == "savage_ground_slam":
		if is_on_floor():
			VfxHelper.spawn_ground_slam_impact(vfx_parent, _get_exact_limb_floor_pos(), col, 1.05)
		SfxHelper.play(vfx_parent, "ground_bounce", -3.5, 0.76)
		if camera_rig:
			camera_rig.add_shake(0.62)
			camera_rig.add_fov_punch(4.0)
			camera_rig.trigger_impact_frame(1, col, 0.14)
	elif vfx_ms == "bounce_axe_slam":
		SfxHelper.play(vfx_parent, "ground_bounce", -5.0, 1.02)
		if camera_rig:
			camera_rig.add_shake(0.40)
			camera_rig.add_fov_punch(3.0)

	if is_heavy:
		VfxHelper.spawn_foot_dust(vfx_parent, global_position + Vector3(0.0, 0.14, 0.0), col)
		SfxHelper.play(vfx_parent, "dash", -11.0, 0.96)
	else:
		SfxHelper.play(vfx_parent, "dash", -14.0, 1.38 if move_id == "c2" else 1.25)

func _perform_melee_check(
	radius: float,
	damage: float,
	kb_horiz: float,
	kb_vert: float,
	hitstun: float,
	is_strong_mp: bool,
	opens_chase: bool,
	fx_color: Color,
	breaks_guard: bool = false,
	causes_knockdown: bool = false,
	inflict_freeze: float = 0.0,
	causes_bounce: bool = false,
	bounce_vy: float = 8.0,
	allow_360: bool = false
) -> bool:
	return _perform_melee_check_origin(
		global_position,
		facing_dir,
		radius * 0.55,
		radius * 0.72 + 0.5,
		-0.20,
		damage,
		kb_horiz,
		kb_vert,
		hitstun,
		is_strong_mp,
		opens_chase,
		fx_color,
		breaks_guard,
		causes_knockdown,
		inflict_freeze,
		causes_bounce,
		bounce_vy,
		allow_360
	)

func _can_hit_target_vertically(
	origin_pos: Vector3,
	target: FighterBase,
	is_aoe_or_line: bool = false,
	kb_vert: float = 0.0,
	opens_chase: bool = false
) -> bool:
	if target == null:
		return false
	var dy_signed := target.global_position.y - origin_pos.y
	var dy_abs := absf(dy_signed)
	var scale_pad := 0.0
	if scale.y > 1.35 or boss_hit_hook.is_valid() or (is_awakened and sd_rig != null and sd_rig.get_awakening_rig_scale() > 1.35):
		scale_pad += 0.85
	if target.scale.y > 1.35 or target.boss_hit_hook.is_valid() or (target.is_awakened and target.awakening_stage == 1 and target.accessory_id == CharacterStyleData.AccessoryId.OP_KAIDO):
		scale_pad += 0.85

	var m_style := str(_active_move.get("motion_style", ""))
	var h_zone := str(_active_move.get("hit_zone", ""))
	var move_id := str(_active_move.get("id", ""))
	var self_lift := float(_active_move.get("self_lift_vy", 0.0))
	var is_true_air_atk := (
		(not _started_attack_on_floor)
		or self_lift > 0.5
		or move_id.begins_with("air_")
		or move_id.begins_with("j_")
		or move_id.ends_with("_chase")
		or _special_mode in [
			"brawler_air_c", "agile_air_chain", "air_dive", "esper_air_c", "cyber_rain",
			"morph_agile_air_fin", "jw_agile_air_upper", "morph_bal_air_fin", "morph_heavy_air_fin"
		]
	)
	var is_plunge_dive := (not is_on_floor()) and (
		_special_mode in [
			"air_dive", "flame_meteor", "sasuke_chidori_dive", "zoro_tiger_hunt", "luffy_gigant_axe",
			"naruto_oodama_drop", "kaido_dragon_twister", "magma_crimson_drop", "ice_glacier_drop",
			"law_takt_air", "shanks_divine_dive", "itachi_crow_storm", "pain_almighty_drop",
			"yasuo_airblade", "leesin_resonating_drop", "zed_shadow_drop", "lux_prismatic_drop",
			"gravity_meteor_slam", "morph_bal_air_fin", "morph_heavy_air_fin",
			"awk_gravity_nebula_drop", "awk_yasuo_sky_rend", "awk_leesin_thunder_drop",
			"awk_zed_cosmic_drop", "awk_lux_starlight_drop"
		]
		or m_style in ["air_dive_kick", "overhead_slam"]
		or velocity.y < -3.5
	)
	var is_anti_air_launcher := (
		h_zone == "launcher"
		or m_style in ["uppercut_launch", "sky_upper_launch", "sky_kick_launch", "aqua_rising_launch"]
		or kb_vert >= 8.0
		or (opens_chase and kb_vert >= 4.0)
	)
	var is_tall_pillar_or_beam := (
		(is_aoe_or_line and _special_mode in [
			"flame_eruption", "naruto_bijuu_beam", "itachi_susanoo", "lux_final_spark",
			"awk_lux_super_spark", "awk_cyber_orbital", "awk_yasuo_crimson_tornado"
		])
		or _special_mode in ["yasuo_last_breath", "awk_yasuo_nightbringer_r"]
	)

	# 1) P1-1 Strict OTG Elevation Gate: victim DOWNED on floor/platform NEVER gets hit across >0.65m vertical cliff!
	var target_is_downed := (target.state == State.DOWNED or target._down_hit_recovery)
	if target_is_downed:
		if is_plunge_dive and dy_signed <= CLIFF_MELEE_MAX_DY + scale_pad and dy_signed >= -1.65 - scale_pad:
			return true
		return dy_abs <= CLIFF_MELEE_MAX_DY + scale_pad

	# 2) Victim grounded on a floor/ledge/platform (e.g. Colosseum 1.40m dais vs 0.0m main floor):
	var target_on_surface := (target.is_on_floor() or target.is_grounded_for_hit_reaction())
	if target_on_surface:
		if is_tall_pillar_or_beam:
			return dy_signed >= -CLIFF_MELEE_MAX_DY - scale_pad and dy_signed <= 2.40 + scale_pad
		if (not is_on_floor()) or is_true_air_atk or is_plunge_dive or origin_pos.y > global_position.y + 0.35:
			return dy_signed >= -2.65 - scale_pad and dy_signed <= CLIFF_MELEE_MAX_DY + scale_pad
		return dy_abs <= CLIFF_MELEE_MAX_DY + scale_pad

	# 3) Victim is genuinely AIRBORNE (mid-air jump / launch / ground-bounce juggle — NOT on a cliff surface):
	if target.hit_state == HitState.GROUND_BOUNCE or (target.state == State.STUNNED and target._victim_jw_bounce_count >= 1):
		return dy_signed >= -1.20 - scale_pad and dy_signed <= 2.15 + scale_pad
	if (h_zone == "low" or m_style == "low_sweep_kick") and is_on_floor() and kb_vert < 2.0 and not is_aoe_or_line:
		return dy_abs <= 0.95 + scale_pad
	return dy_signed >= -2.85 - scale_pad and dy_signed <= 3.25 + scale_pad

var _reach_streak_seq: int = -1
var _reach_streak_at: float = 0.0
var _reach_hit_index: int = 0
# the basic-move limb whip (VfxHelper.spawn_martial_limb_whip) of the current cast: while it is still on screen the
# reach rings step aside from the stretch it covers
var _reach_whip_seq: int = -1
var _reach_whip_at: float = 0.0
var _reach_whip_end: float = 0.0
var _reach_whip_dur: float = 0.0

# Limb history for the auto reach VFX: the four limb sockets + chest over the last frames of the current cast
# (sampled right after the rig pose update, only while a martial body attacks, never headless). Velocities at the
# check bend the reach path, pick the move's kind when its style is unknown, and catch a move whose data names the
# wrong side (the mirror limb that is really out front and moving wins).
const REACH_HIST_MAX := 6
const REACH_SOCKETS: PackedStringArray = ["left_hand", "right_hand", "left_foot", "right_foot", "chest"]
const REACH_MIRROR := {"left_hand": "right_hand", "right_hand": "left_hand", "left_foot": "right_foot", "right_foot": "left_foot"}
static var _reach_hist_headless: int = -1
var _reach_hist_pos := PackedVector3Array()  # REACH_SOCKETS.size() entries per sample
var _reach_hist_time := PackedFloat64Array()
var _reach_hist_seq: int = -1
var _reach_hist_clock: float = 0.0

const REACH_CHOREO := preload("res://scripts/rig/combat_motion_choreographer.gd")
# Reach-effect kind from the style the rig REALLY plays (CombatMotionChoreographer.resolve_body_morph_attack_style,
# the same two steps as sd_character_rig), not the data label: balanced gloves C3 says axe slam but plays a hook,
# agile dash C says low sweep but plays a flying kick. Styles not listed fall back to the limb's velocity.
const REACH_STYLE_KIND := {
	"mixamo_lead_jab": "jab", "mixamo_cross_punch": "jab", "mixamo_body_jab_cross": "jab", "jab_left": "jab",
	"cross_right": "jab", "rapid_flurry": "jab", "mixamo_knee_jabs_uppercut": "jab",
	"mixamo_hook_punch": "hook", "bal_duck_hook": "hook", "mocap_accad_body_hook": "hook", "body_hook_left": "hook",
	"mixamo_mutant_punch": "hook", "mixamo_elbow_punch": "hook", "mixamo_mutant_swiping": "hook",
	"mixamo_uppercut": "rise", "uppercut_launch": "rise", "sky_kick_launch": "rise", "sky_upper_launch": "rise",
	"aqua_rising_launch": "rise",
	"mixamo_roundhouse_kick": "round", "roundhouse_kick": "round", "mixamo_mma_kick": "round",
	"mixamo_martelo_kick": "round", "mixamo_meia_lua": "round",
	"mixamo_side_kick": "piston", "mixamo_chapa_kick": "piston", "mixamo_flying_kick": "piston",
	"mixamo_drop_kick": "piston", "mixamo_bencao_kick": "piston", "knee_strike": "piston", "dash_shoulder_ram": "piston",
	"mixamo_chapa_giratoria": "spin", "mixamo_hurricane_kick": "spin", "mixamo_spinning_back_kick": "spin",
	"mixamo_armada_kick": "spin", "mocap_tkd_jump_spin_kick": "spin", "mocap_tkd_spin_combo": "spin",
	"bounce_axe_slam": "chop", "mocap_accad_axe_kick": "chop", "mixamo_heavy_slam": "chop", "overhead_slam": "chop",
	"heavy_air_slam": "chop",
	"heavy_ground_pound": "pound", "savage_ground_slam": "pound", "mocap_m2m_ground_pound": "pound",
	"low_sweep_kick": "sweep", "agile_sand_kick": "sweep",
	"heavy_hand_clap": "push",
}
# Styles whose rig strikes with a different limb than the data socket names (balanced gloves X-hold says right_hand
# but plays the same leg axe kick as bare): the reach effect starts from the limb that really strikes.
const REACH_STYLE_SOCKET := {"bounce_axe_slam": "right_foot", "mocap_accad_axe_kick": "right_foot"}
# jw_agile_air_upper: Jungwon's 2.65 m slash arc + vortex swallow the whole span (an arrival inside it never reads)
const REACH_NO_AUTO_MODES: PackedStringArray = ["bat_swing", "guard_counter", "charge_break", "jw_agile_air_upper"]
# Where Jungwon's own special effect already draws, the auto rings step aside. special_mode: [x_min, floor_x,
# drop_release, drop_rings]; x_min / floor_x = horizontal distance ahead of the attacker below which mid rings /
# floor marks are skipped; drop_release: the special owns the limb end too (and a contact inside its span draws
# nothing at all); drop_rings: no mid rings anywhere (release + arrival only).
const REACH_JW_COVER := {
	"morph_agile_sand_kick": [2.90, 2.90, true, true],   # sand fan 0.45-2.9 m
	"morph_bal_duck_hook": [2.20, 0.00, true, false],    # two dash streaks ~2.0 m + spark at 0.95 m
	"morph_heavy_hand_clap": [2.20, 3.00, true, false],  # sonic ring 0.55 -> 2.07 m
	"morph_agile_zx_launch": [2.10, 1.50, false, false], # rising ring at the feet + air lines + whip to ~2.1 m
	"morph_bal_zx_bounce": [0.00, 2.50, false, false],   # floor ring at 0.95 m, r -> 1.55
	"morph_heavy_dxc_lockon": [1.90, 2.90, true, true],  # chest-high ring 0.45 -> 1.65 m + floor ring / crater
	"morph_agile_zxc": [2.20, 2.30, false, false],       # 3 focus rings at 0.9 m + side air lines
	"morph_bal_zxc": [2.20, 2.80, true, false],          # floor ring + 2 chest rings + streak ~2.0 m
	"morph_bal_charge_bounce": [0.00, 3.60, false, false], # X-hold MAX: the red charge disc covers the floor to the victim
}
const REACH_JW_FALLBACK := [0.00, 2.10, false, false]   # any other morph_ / jw_ mode: Jungwon's fallback floor ring
const REACH_JW_NONE := [0.00, 0.00, false, false]

func _reach_cast_key() -> int:
	return _net_atk_seq if net_client_puppet else _attack_cast_seq

func _is_reach_martial() -> bool:
	return body_morph_id in [BODY_MORPH.BODY_BALANCED, BODY_MORPH.BODY_AGILE, BODY_MORPH.BODY_HEAVY] and body_weapon_id in [BODY_MORPH.WEAPON_BARE, BODY_MORPH.WEAPON_GLOVES]

func _sample_reach_history(delta: float) -> void:
	if state != State.ATTACK or _active_move.is_empty() or not _is_reach_martial():
		return
	if _reach_hist_headless < 0:
		_reach_hist_headless = 1 if DisplayServer.get_name() == "headless" else 0
	if _reach_hist_headless == 1:
		return
	var ns := REACH_SOCKETS.size()
	if _reach_hist_seq != _reach_cast_key():
		_reach_hist_seq = _reach_cast_key()
		_reach_hist_pos.clear()
		_reach_hist_time.clear()
	_reach_hist_clock += maxf(delta, 0.0)
	var now := _reach_hist_clock
	var n := _reach_hist_time.size()
	if n == 0 or now - _reach_hist_time[n - 1] >= 0.004:
		if n >= REACH_HIST_MAX:
			_reach_hist_pos = _reach_hist_pos.slice(ns)
			_reach_hist_time.remove_at(0)
		_reach_hist_time.append(now)
		_reach_hist_pos.resize(_reach_hist_time.size() * ns)
	var base := (_reach_hist_time.size() - 1) * ns
	for s in ns:
		var p := _get_attack_emit_transform(REACH_SOCKETS[s]).origin
		_reach_hist_pos[base + s] = p if p.is_finite() else Vector3.INF

## A socket's velocity (m/s) at the check from the history (window = the last 3 samples); ZERO without history
## or on a teleport-sized jump (>= 40 m/s).
func _reach_sock_velocity(sock: String, cur: Vector3) -> Vector3:
	var s := REACH_SOCKETS.find(sock)
	var n := _reach_hist_time.size()
	if s < 0 or _reach_hist_seq != _reach_cast_key() or n < 2:
		return Vector3.ZERO
	var i0 := maxi(0, n - 3)
	var dt := _reach_hist_time[n - 1] - _reach_hist_time[i0]
	var p0 := _reach_hist_pos[i0 * REACH_SOCKETS.size() + s]
	if dt < 0.008 or not p0.is_finite():
		return Vector3.ZERO
	var v := (cur - p0) / dt
	return v if v.is_finite() and v.length() < 40.0 else Vector3.ZERO

## Where the reach effect should aim on the victim: its real body centre. Standing victims keep the usual waist
## height; downed / OTG / airborne ones use their spine bones (a lying body's centre is ~0.25 m off the floor, the
## old fixed +0.9 m aimed the effect over it). Call BEFORE the hit snaps the victim into its reaction pose.
func _reach_victim_center() -> Vector3:
	var lying := state == State.DOWNED or _down_hit_recovery or hit_state == HitState.DOWNED_OTG_PICKUP
	if not lying and (is_on_floor() or net_client_puppet):
		return global_position + Vector3(0.0, 0.9, 0.0)
	if sd_rig != null and sd_rig.has_method("get_hit_zone_world_point"):
		var c: Vector3 = sd_rig.call("get_hit_zone_world_point", "body")
		if c.is_finite() and c.distance_to(global_position) < 2.0:
			c.y = clampf(c.y, global_position.y + 0.12, global_position.y + 1.1)
			return c
	return global_position + Vector3(0.0, 0.25 if lying else 0.9, 0.0)

# Martial bodies (bare/gloves): the limb whip and the special-move effects stop ~1-1.5m out while the hit volume
# reaches 3-4m, so long hits landed with nothing drawn between limb and target. At the check that LANDS (range /
# timing untouched; whiffs draw nothing) the controller draws the air pressure that crossed that gap, shaped by
# the move itself (see _draw_reach_vfx / HitStateVfxController.play_reach_vfx).
## hit: the check's real arguments (kb_h, kb_v, strong, breaks_guard, knockdown, bounce) + the victim's state
## before the hit (tstate: ground / downed / juggle).
func _spawn_reach_streak(origin_pos: Vector3, dir_use: Vector3, hit_target: FighterBase, hit_center: Vector3, hit: Dictionary = {}) -> void:
	if hit_target == null or not is_instance_valid(hit_target) or not hit_center.is_finite():
		return
	if state != State.ATTACK or not origin_pos.is_equal_approx(global_position):
		return
	# multi-hit specials space their hits >= 80 ms apart; single-hit moves draw once per cast (_draw_reach_vfx)
	if _attack_cast_seq == _reach_streak_seq and _attack_elapsed - _reach_streak_at < 0.075:
		return
	if _draw_reach_vfx(origin_pos, dir_use, hit_target, hit_center, _hitstop_timer, is_on_floor(), hit):
		_reach_streak_at = _attack_elapsed

## Online clients: every fighter there is a puppet and the melee check above never runs, so the victim side calls
## this when a snapshot shows it just lost HP. The attacker is the martial puppet mid-attack facing it within reach;
## the same effect is drawn from the snapshot data already there (no new network messages).
func _notify_reach_hit_on_puppet() -> void:
	if not net_client_puppet or not is_inside_tree():
		return
	var best: FighterBase = null
	var best_score := -1.0
	for node in get_tree().get_nodes_in_group("fighters"):
		var f := node as FighterBase
		if f == null or f == self or not is_instance_valid(f) or not f.net_client_puppet or f.is_dead_or_respawning:
			continue
		if f.state != State.ATTACK or f._active_move.is_empty() or f._attack_phase == "windup" or not f._is_reach_martial() or f.is_allied_with(self):
			continue
		var to := Vector3(global_position.x - f.global_position.x, 0.0, global_position.z - f.global_position.z)
		var dist := to.length()
		if dist < 1.5 or dist > 5.6:
			continue
		var facing := Vector3(f.facing_dir.x, 0.0, f.facing_dir.z).normalized()
		var score := facing.dot(to / dist)
		if score > 0.6 and score > best_score:
			best_score = score
			best = f
	if best != null:
		best._spawn_reach_streak_puppet(self)

func _spawn_reach_streak_puppet(victim: FighterBase) -> void:
	var now := Time.get_ticks_msec() * 0.001
	if _reach_cast_key() == _reach_streak_seq and now - _reach_streak_at < 0.075:
		return
	var dir_use := Vector3(facing_dir.x, 0.0, facing_dir.z)
	if dir_use.length_squared() < 0.0001:
		return
	var grounded := absf(velocity.y) < 1.2 and global_position.y < victim.global_position.y + 0.3
	if _draw_reach_vfx(global_position, dir_use.normalized(), victim, victim._reach_victim_center(), 0.05, grounded):
		_reach_streak_at = now

## The style the rig really plays for the active move (same two steps as sd_character_rig.update_pose).
func _reach_resolved_style() -> String:
	var mid := str(_active_move.get("id", ""))
	var arch := get_weapon_archetype()
	var rs := REACH_CHOREO.resolve_motion_style(str(_active_move.get("motion_style", "")), mid, arch, _resolve_rig_combo_step(), int(State.ATTACK))
	return REACH_CHOREO.resolve_body_morph_attack_style(body_morph_id, mid, rs, arch)

## Kind of reach effect (controller REACH_KIND) for the move in hand. Order matters: modes with their own picture
## -> dives -> the played style -> the limb's velocity at the check. "" = draw nothing.
func _reach_classify(rs: String, sock: String, limb: Vector3, limb_vel: Vector3, fwd: Vector3, grounded: bool) -> String:
	if _special_mode in REACH_NO_AUTO_MODES:
		return ""
	if _special_mode == "air_dive" or (sock == "chest" and not grounded):
		return "dive"
	var k := str(REACH_STYLE_KIND.get(rs, ""))
	if k != "":
		return k
	var foot := sock.ends_with("foot")
	var sp := limb_vel.length()
	if sp >= 2.0:
		var vn := limb_vel / sp
		if vn.y > 0.5:
			return "rise"
		if vn.y < -0.5:
			return "chop"
		if absf(vn.dot(fwd.cross(Vector3.UP).normalized())) > 0.55:
			return "round" if foot else "hook"
	if not grounded and velocity.y < -3.5:
		return "dive"
	if foot and grounded and limb.y - global_position.y < 0.35:
		return "sweep"
	return "piston" if foot else "jab"

func _reach_socket_pos(sock: String, waist: Vector3, dir_use: Vector3) -> Vector3:
	var p := _get_attack_emit_transform(sock).origin
	if not p.is_finite() or p.distance_to(waist) > 2.2:
		p = waist + dir_use * 0.28
	return p

func _draw_reach_vfx(origin_pos: Vector3, dir_use: Vector3, victim: FighterBase, center: Vector3, hold: float, grounded: bool, hit: Dictionary = {}) -> bool:
	if not VfxQualityFlags.is_enabled("ENABLE_AUTO_REACH_VFX", VfxQualityFlags.ENABLE_AUTO_REACH_VFX) or not _is_reach_martial():
		return false
	var mv := _active_move
	var key := _reach_cast_key()
	var hits := maxi(1, int(mv.get("hits", 1)))
	if hits <= 1 and key == _reach_streak_seq:
		return false  # one wave per cast: a dive / air kick checks every tick until it connects
	var waist := origin_pos + Vector3(0.0, 0.95, 0.0)
	var rs := _reach_resolved_style()
	# the striking limb: the move's socket (or the limb the played style really strikes with), unless its mirror is
	# clearly the limb out front: well ahead and out, or ahead and moving faster (a flying kick's folded leg vs the
	# extended one both move at the body's speed)
	var sock := str(mv.get("emit_socket", "right_hand"))
	if sock.ends_with("hand") and REACH_STYLE_SOCKET.has(rs):
		sock = str(REACH_STYLE_SOCKET[rs])
	var limb := _reach_socket_pos(sock, waist, dir_use)
	var limb_vel := _reach_sock_velocity(sock, limb)
	var mirror := str(REACH_MIRROR.get(sock, ""))
	if mirror != "":
		var m_pos := _reach_socket_pos(mirror, waist, dir_use)
		var m_vel := _reach_sock_velocity(mirror, m_pos)
		var ahead := (m_pos - limb).dot(dir_use)
		if (ahead > 0.45 and (m_pos - origin_pos).dot(dir_use) >= 0.50) or (ahead > 0.30 and m_vel.length() > maxf(3.0, 1.2 * limb_vel.length())):
			sock = mirror
			limb = m_pos
			limb_vel = m_vel
	limb.y = clampf(limb.y, origin_pos.y + 0.15, origin_pos.y + 2.0)
	var kind := _reach_classify(rs, sock, limb, limb_vel, dir_use, grounded)
	if kind == "":
		return false
	# contact: the victim's body surface (~0.28 m capsule), at the height of the zone the move strikes; a lying /
	# juggled victim is aimed at where its body really is (state taken BEFORE the hit)
	var feet := victim.global_position
	var tstate := str(hit.get("tstate", ""))
	if tstate == "":
		tstate = "downed" if center.y < feet.y + 0.6 else "ground"
	elif tstate == "ground" and center.y < feet.y + 0.6:
		tstate = "downed"
	var zone := str(mv.get("hit_zone", ""))
	if zone == "low" and limb.y - feet.y > 0.90:
		zone = ""  # the data says sliding kick but the rig plays a high flying kick: the limb's own height wins
	var crumple := bool(mv.get("kneel_stagger", false)) or "body_crumple" in [str(mv.get("ground_reaction", "")), str(mv.get("fighter_hit_reaction", ""))]
	var flat_in := Vector3(center.x - limb.x, 0.0, center.z - limb.z)
	if flat_in.dot(dir_use) < 1.20:
		return false  # the limb is already at the victim: nothing crossed a gap
	var d_flat := flat_in.normalized()
	var surf := Vector3(center.x, 0.0, center.z) - d_flat * 0.28
	# early check (the limb not out yet, e.g. a spin kick's foot still behind): the wave starts at the hip and its
	# height says nothing about where the strike lands
	var limb_fwd := (limb - origin_pos).dot(dir_use)
	var early := limb_fwd < 0.50 and not kind in ["sweep", "pound", "dive", "push"]
	# the struck zone is a height BAND the limb's own height is kept inside (the wave arrives along the limb line)
	var band := Vector2(0.55, 1.15)
	match zone:
		"head":
			band = Vector2(1.05, 1.28)
		"body":
			band = Vector2(0.80, 1.05)
		"low":
			band = Vector2(0.30, 0.60)
		"launcher":
			band = Vector2(0.60, 0.88)  # under the chest: Jungwon's launch rings keep the body
		"slam":
			band = Vector2(0.95, 1.30)
	var ty := clampf(limb.y, feet.y + band.x, feet.y + band.y)
	if early:
		ty = feet.y + (band.x + band.y) * 0.5
	elif not kind in ["chop", "dive"]:
		ty = clampf(ty, limb.y - 0.45, limb.y + 0.45)  # the zone bends the line, it never snaps it
	if crumple:
		ty -= 0.08
	var standing := tstate == "ground"
	if standing and kind == "rise":
		ty = clampf(feet.y + maxf(band.y, 0.80), limb.y, limb.y + 0.80)  # a launch lands at the belly, not the knee the foot starts from
	elif standing and kind in ["chop", "dive"]:
		ty = clampf(ty, feet.y + 0.95, feet.y + 1.15)  # dropped onto the shoulder line, not over the head the raised limb points at
	if tstate == "downed" or tstate == "juggle":
		ty = center.y
	if kind == "sweep":
		ty = feet.y + 0.12
	elif standing:
		ty = clampf(ty, feet.y + 0.25, center.y + 0.50)
	ty = minf(ty, feet.y + 1.45)
	var tip := Vector3(surf.x, ty, surf.z)
	var path_from := (waist.lerp(limb, 0.5) + dir_use * 0.20) if early else limb
	# Jungwon's own special effect keeps its span; so does the basic-move limb whip while it is still on screen
	var cover: Array = REACH_JW_COVER.get(_special_mode, REACH_JW_FALLBACK if (_special_mode.begins_with("morph_") or _special_mode.begins_with("jw_")) else REACH_JW_NONE)
	var x_min := float(cover[0])
	var whip := _reach_whip_seq == key and _attack_elapsed - _reach_whip_at < _reach_whip_dur
	if whip:
		x_min = maxf(x_min, _reach_whip_end + 0.05)
	# a contact inside Jungwon's own special / the whip draws nothing: that effect already draws the hit there
	var tip_fwd := (tip - origin_pos).dot(dir_use)
	if float(cover[0]) > 0.0 and tip_fwd < float(cover[0]) - 0.20:
		return false
	if whip and tip_fwd - 0.26 < _reach_whip_end + 0.15:
		return false
	var body_r := 0.40
	if collision_shape and collision_shape.shape is CapsuleShape3D:
		body_r = (collision_shape.shape as CapsuleShape3D).radius
	var vfx_ctrl := _get_hit_state_vfx_controller()
	if vfx_ctrl == null:
		return false
	var idx := _multi_hit_stage - 1 if (hits > 1 and _multi_hit_stage > 0) else (_reach_hit_index + 1 if key == _reach_streak_seq else 0)
	_reach_hit_index = idx
	_reach_streak_seq = key
	var last := idx >= hits - 1
	var kb_h := float(hit.get("kb_h", mv.get("kb_horiz", 0.0)))
	var kb_v := float(hit.get("kb_v", mv.get("kb_vert", 0.0)))
	var launch := kb_v >= 8.0 or zone == "launcher"
	var wu := float(mv.get("windup", 0.12))
	var mid := str(mv.get("id", ""))
	var beat := 0
	if mid.length() == 2 and (mid[0] == "c" or mid[0] == "x") and mid[1].is_valid_int():
		beat = clampi(int(mid[1]) - 1, 0, 2)
	var col := HitStateVfxController.COL_REACH_AGILE if body_morph_id == BODY_MORPH.BODY_AGILE else (HitStateVfxController.COL_REACH_HEAVY if body_morph_id == BODY_MORPH.BODY_HEAVY else HitStateVfxController.COL_REACH_BALANCED)
	var body := "agile" if body_morph_id == BODY_MORPH.BODY_AGILE else ("heavy" if body_morph_id == BODY_MORPH.BODY_HEAVY else "balanced")
	var air := not grounded
	vfx_ctrl.call("play_reach_vfx", path_from, tip, kind == "sweep", col, key, {
		"kind": kind, "body": body, "gloves": body_weapon_id == BODY_MORPH.WEAPON_GLOVES,
		"side": 1 if sock.begins_with("right") else (-1 if sock.begins_with("left") else 0), "hand": sock.ends_with("hand"),  # chest (belly press / shoulder ram) is neither
		"hit_index": idx, "hits": hits, "last": last,
		"floor_y": minf(origin_pos.y, feet.y), "root": origin_pos, "fwd": dir_use, "feet": feet,
		"swing": limb_vel, "body_vel": velocity, "hold": hold, "motion": rs, "tstate": tstate,
		"early": early, "air": air, "falling": air and velocity.y < -3.0,
		# a real rush only: combo step-ins (agile C3 / sky kicks, 6-7.4 m/s) are not dashes
		"dash": _special_mode == "dash_attack" or mv.has("dash_lunge_dist") or float(mv.get("step_in_impulse", 0.0)) >= 10.0,
		"strong": bool(hit.get("strong", false)) or bool(mv.get("is_strong_mp", false)) or bool(mv.get("hyper_armor", false)),
		"finisher": last and (bool(mv.get("chain_finisher", false)) or bool(hit.get("knockdown", mv.get("causes_knockdown", false))) or hits > 1),
		"guard_break": last and (bool(hit.get("breaks_guard", false)) or bool(mv.get("breaks_guard", false))),
		"bounce": bool(hit.get("bounce", mv.get("causes_bounce", false))),
		"echo": bool(mv.get("jw_mp_second_bounce", false)),
		"crumple": crumple, "launch": launch, "charged": _special_mode.contains("charge"),
		"spike": kb_v <= -4.0 or zone == "slam",
		"push": kb_h >= 8.0 and not launch,
		"corkscrew": float(mv.get("self_lift_vy", 0.0)) > 0.0,
		"rhythm": -1 if wu <= 0.09 else (1 if wu >= 0.20 else 0),
		"elem": str(mv.get("vfx_element", "")), "fx_color": mv.get("fx_color", col),
		"sand": rs == "agile_sand_kick", "beat": beat, "move_hash": hash(mid + rs), "damage": float(mv.get("damage", 4.0)),
		"kb_h": kb_h, "kb_v": kb_v,
		"cover_x": x_min, "cover_x_jw": float(cover[0]), "floor_x": float(cover[1]), "whip": whip,
		"drop_release": bool(cover[2]) or whip, "drop_rings": bool(cover[3]), "body_r": body_r,
	})
	return true

func _perform_melee_check_origin(
	origin_pos: Vector3,
	fwd_dir: Vector3,
	center_off: float,
	eff_radius: float,
	arc_dot: float,
	damage: float,
	kb_horiz: float,
	kb_vert: float,
	hitstun: float,
	is_strong_mp: bool,
	opens_chase: bool,
	fx_color: Color,
	breaks_guard: bool = false,
	causes_knockdown: bool = false,
	inflict_freeze: float = 0.0,
	causes_bounce: bool = false,
	bounce_vy: float = 8.0,
	allow_360: bool = false,
	capsule_half_width: float = -1.0,
	capsule_reach_len: float = -1.0
) -> bool:
	var dir_use := Vector3(fwd_dir.x, 0.0, fwd_dir.z)
	dir_use = dir_use.normalized() if dir_use.length_squared() > 0.0001 else facing_dir
	var hit_origin := origin_pos + Vector3(0.0, 0.9, 0.0) + dir_use * center_off
	var hit_any := false
	var use_swept_capsule := (capsule_reach_len > 0.0 and capsule_half_width > 0.0 and not allow_360)
	var first_hit_target: FighterBase = null
	var first_hit_center := Vector3.INF
	var first_hit_tstate := ""

	for node in get_tree().get_nodes_in_group("fighters").duplicate():
		if node == self or not is_instance_valid(node) or is_allied_with(node):
			continue
		var target := node as FighterBase
		if target == null or target.is_dead_or_respawning:
			continue
		if net_client_puppet or target.net_client_puppet:
			continue
		if not _can_hit_target_vertically(origin_pos, target, false, kb_vert, opens_chase):
			continue
		var target_dragon_bonus := 0.65 if (target.is_awakened and target.awakening_stage == 1 and target.accessory_id == CharacterStyleData.AccessoryId.OP_KAIDO) else 0.0
		var target_is_bounce_air := (target.hit_state == HitState.GROUND_BOUNCE or (target.state == State.STUNNED and (not target.is_on_floor() or target.global_position.y > 0.20)))
		var flat_to_t := Vector3(target.global_position.x - origin_pos.x, 0.0, target.global_position.z - origin_pos.z)
		var flat_d := flat_to_t.length()
		var hit_ok := false
		if use_swept_capsule:
			var dy := absf(target.global_position.y - origin_pos.y)
			var max_dy := (2.15 if target_is_bounce_air else 1.48) + target_dragon_bonus * 0.5
			if dy <= max_dy:
				var fwd_proj := flat_to_t.dot(dir_use)
				var is_honest_heavy := (body_morph_id == BODY_MORPH.BODY_HEAVY)
				var reach_pad := 0.0 if is_honest_heavy else 0.14
				var width_pad := 0.0 if is_honest_heavy else 0.18
				if fwd_proj >= -0.10 - target_dragon_bonus * 0.35 and fwd_proj <= capsule_reach_len + reach_pad + target_dragon_bonus:
					var clamped_t := clampf(fwd_proj, 0.12, maxf(0.35, capsule_reach_len - 0.10))
					var closest_pt := dir_use * clamped_t
					var lat_d := (flat_to_t - closest_pt).length()
					if lat_d <= capsule_half_width + width_pad + target_dragon_bonus:
						hit_ok = true
		else:
			if not allow_360 and flat_d > 0.55 and dir_use.dot(flat_to_t / flat_d) < arc_dot:
				continue
			var target_center := target.global_position + Vector3(0.0, 0.9, 0.0)
			var eff_hit_origin := hit_origin
			if target_is_bounce_air and target.global_position.y <= origin_pos.y + 2.05:
				eff_hit_origin.y = clampf(target_center.y, origin_pos.y + 0.75, origin_pos.y + 2.25)
			if eff_hit_origin.distance_to(target_center) <= eff_radius + target_dragon_bonus:
				hit_ok = true
		if hit_ok:
			var kb_dir := (target.global_position - origin_pos)
			kb_dir.y = 0.0
			if kb_dir.length_squared() < 0.001:
				kb_dir = dir_use
			kb_dir = kb_dir.normalized()
			var target_was_downed := (target.state == State.DOWNED)
			var pre_hit_center := target._reach_victim_center() if first_hit_target == null else Vector3.INF
			var pre_tstate := "downed" if target_was_downed else ("juggle" if target_is_bounce_air else "ground")
			var landed := target.receive_hit(self, damage, kb_dir, kb_horiz, kb_vert, hitstun, fx_color, breaks_guard, causes_knockdown, opens_chase, causes_bounce, bounce_vy, false)
			if landed:
				hit_any = true
				if first_hit_target == null:
					first_hit_target = target
					first_hit_center = pre_hit_center
					first_hit_tstate = pre_tstate
				var was_blocked := (target.state == State.GUARD)
				if inflict_freeze > 0.0 and not was_blocked and not target.is_dead_or_respawning:
					target.apply_freeze(minf(inflict_freeze, FREEZE_MAX_DURATION))
				on_attack_landed(is_strong_mp, target, opens_chase, true, false, was_blocked, target_was_downed)
	if first_hit_target != null:
		_spawn_reach_streak(origin_pos, dir_use, first_hit_target, first_hit_center, {
			"kb_h": kb_horiz, "kb_v": kb_vert, "strong": is_strong_mp, "breaks_guard": breaks_guard,
			"knockdown": causes_knockdown, "bounce": causes_bounce, "tstate": first_hit_tstate,
		})
	return hit_any

func _perform_line_pierce(
	length: float,
	width: float,
	damage: float,
	kb_horiz: float,
	kb_vert: float,
	hitstun: float,
	fx_color: Color,
	breaks_guard: bool = false,
	causes_knockdown: bool = false,
	opens_chase: bool = false,
	inflict_freeze: float = 0.0,
	causes_bounce: bool = false,
	bounce_vy: float = 8.0
) -> void:
	var line_mp := bool(_active_move.get("is_strong_mp", false))
	_line_pierce_hit_any = false
	for node in get_tree().get_nodes_in_group("fighters").duplicate():
		if node == self or not is_instance_valid(node) or is_allied_with(node):
			continue
		var target := node as FighterBase
		if target == null or target.is_dead_or_respawning:
			continue
		if net_client_puppet or target.net_client_puppet:
			continue
		if not _can_hit_target_vertically(global_position, target, true, kb_vert, opens_chase):
			continue
		var rel := target.global_position - global_position
		rel.y = 0.0
		var along := rel.dot(facing_dir)
		if along >= -0.3 and along <= length:
			var perp := (rel - facing_dir * along).length()
			if perp <= width:
				var target_was_downed := (target.state == State.DOWNED)
				var landed := target.receive_hit(self, damage, facing_dir, kb_horiz, kb_vert, hitstun, fx_color, breaks_guard, causes_knockdown, opens_chase, causes_bounce, bounce_vy, true)
				if landed:
					_line_pierce_hit_any = true
					var was_blocked := (target.state == State.GUARD)
					if inflict_freeze > 0.0 and not was_blocked and not target.is_dead_or_respawning:
						target.apply_freeze(minf(inflict_freeze, FREEZE_MAX_DURATION))
					on_attack_landed(line_mp, target, opens_chase, true, false, was_blocked, target_was_downed)

func _perform_aoe_at(
	center: Vector3,
	radius: float,
	damage: float,
	kb_horiz: float,
	kb_vert: float,
	hitstun: float,
	is_strong_mp: bool,
	fx_color: Color,
	breaks_guard: bool = false,
	causes_knockdown: bool = false,
	inflict_freeze: float = 0.0,
	causes_bounce: bool = false,
	bounce_vy: float = 8.0,
	opens_chase: bool = false
) -> void:
	for node in get_tree().get_nodes_in_group("fighters").duplicate():
		if node == self or not is_instance_valid(node) or is_allied_with(node):
			continue
		var target := node as FighterBase
		if target == null or target.is_dead_or_respawning:
			continue
		if net_client_puppet or target.net_client_puppet:
			continue
		if not _can_hit_target_vertically(center, target, true, kb_vert, opens_chase):
			continue
		if center.distance_to(target.global_position + Vector3(0.0, 0.8, 0.0)) <= radius:
			var kb_dir := target.global_position - center
			kb_dir.y = 0.0
			if kb_dir.length_squared() < 0.001:
				kb_dir = facing_dir
			var target_was_downed := (target.state == State.DOWNED)
			var landed := target.receive_hit(self, damage, kb_dir.normalized(), kb_horiz, kb_vert, hitstun, fx_color, breaks_guard, causes_knockdown, opens_chase, causes_bounce, bounce_vy, true)
			if landed:
				var was_blocked := (target.state == State.GUARD)
				if inflict_freeze > 0.0 and not was_blocked and not target.is_dead_or_respawning:
					target.apply_freeze(minf(inflict_freeze, FREEZE_MAX_DURATION))
				on_attack_landed(is_strong_mp, target, opens_chase, true, false, was_blocked, target_was_downed)

func _spawn_custom_projectile(kind: CombatProjectile.ProjKind, dir: Vector3, speed: float, hit_rad: float, dmg: float, kbh: float, kbv: float, stun: float, breaks_g: bool = false, homing: float = 0.0, causes_kd: bool = false, sonic_mark_dur: float = 0.0, explode_rad: float = 0.0, vfx_style: String = "", proj_lifetime: float = 1.4, opens_ch: bool = false) -> void:
	if projectiles_parent == null:
		return
	var proj := CombatProjectile.new()
	var spawn_pos := _get_attack_emit_transform().origin + facing_dir * 0.16
	var fire_dir := dir
	var flat_ground_styles := ["kaido_gust", "amaterasu", "itachi_amaterasu", "lux_singularity", "lux_starlight", "magma_eruption", "akainu_magma_fist"]
	var is_flat_ground := ((vfx_style in flat_ground_styles) or _special_mode == "aim_cyber_laser") and absf(dir.y) < 0.15
	if is_flat_ground:
		var flat_fd := Vector3(dir.x, 0.0, dir.z)
		flat_fd = flat_fd.normalized() if flat_fd.length_squared() > 0.001 else facing_dir
		spawn_pos = global_position + Vector3(0.0, 0.92, 0.0) + flat_fd * 0.68
		fire_dir = flat_fd
	elif bool(_active_move.get("awakened_skill", false)):
		var base_orig := global_position + Vector3(0.0, 0.95, 0.0) + facing_dir * 0.45
		if (spawn_pos - global_position).dot(facing_dir) > 1.05:
			spawn_pos = base_orig.lerp(spawn_pos, 0.30)
		if spawn_pos.y > global_position.y + 1.25 or spawn_pos.y < global_position.y + 0.55:
			spawn_pos.y = global_position.y + 0.95
		if str(_active_move.get("awakened_slot", "")) != "j_x" and fire_dir.y > -0.10:
			var flat_d := Vector3(fire_dir.x, 0.0, fire_dir.z)
			if flat_d.length_squared() > 0.001:
				var aim_p := global_position + Vector3(0.0, 0.95, 0.0) + flat_d.normalized() * 3.2
				fire_dir = (aim_p - spawn_pos).normalized()
	projectiles_parent.add_child(proj)
	proj.global_position = spawn_pos
	var z_lock := _aim_locked_target if (homing > 0.0 and (_is_aiming() or _aim_was_active) and is_instance_valid(_aim_locked_target) and not _aim_locked_target.is_dead_or_respawning) else null
	var eff_acc_id := get_effective_skill_accessory_id()
	var eff_move_id := str(_active_move.get("id", ""))
	if eff_move_id == "" and _special_mode != "":
		eff_move_id = _special_mode
	var eff_style := vfx_style
	if eff_style == "" and eff_acc_id >= 0:
		eff_style = CombatProjectile.resolve_hero_vfx_style(eff_acc_id, kind, eff_move_id, is_awakened)
	proj.setup({
		"kind": kind,
		"owner": self,
		"hero_acc_id": eff_acc_id,
		"move_id": eff_move_id,
		"is_awakened": is_awakened,
		"locked_target": z_lock,
		"velocity": fire_dir * (speed * PROJ_SPEED_SCALE),
		"gravity": 0.0,
		"damage": dmg,
		"kb_horiz": kbh,
		"kb_vert": kbv,
		"hitstun": stun,
		"hit_radius": hit_rad,
		"explode_radius": explode_rad,
		"is_strong_mp": false,
		"gains_mp": false,
		"breaks_guard": breaks_g,
		"causes_knockdown": causes_kd,
		"opens_chase": opens_ch,
		"sonic_mark_duration": sonic_mark_dur,
		"homing": homing if z_lock != null else 0.0,
		"hit_reaction_kind": str(_active_move.get("hit_reaction_kind", "")),
		"vfx_style": eff_style,
		"color": _active_move.get("fx_color", Color.WHITE),
		"lifetime": proj_lifetime,
	})

func _spawn_move_projectile() -> void:
	if projectiles_parent == null or _active_move.is_empty():
		return
	var proj := CombatProjectile.new()
	var spawn_pos := _get_attack_emit_transform().origin + facing_dir * 0.16
	var dir := facing_dir

	var lock_t := _locked_proj_target
	_locked_proj_target = null
	if is_instance_valid(lock_t) and not lock_t.is_dead_or_respawning:
		dir = ((lock_t.global_position + Vector3(0.0, 0.9, 0.0)) - spawn_pos).normalized()
	elif (_is_aiming() or _aim_was_active) and is_instance_valid(_aim_locked_target) and not _aim_locked_target.is_dead_or_respawning:
		dir = ((_aim_locked_target.global_position + Vector3(0.0, 0.9, 0.0)) - spawn_pos).normalized()

	var kind := CombatProjectile.ProjKind.ESPER_WAVE
	var speed := 24.0
	var hit_rad := 1.05
	var custom_kind: int = int(_active_move.get("proj_kind", -1))
	if _special_mode == "cyber_slash":
		kind = CombatProjectile.ProjKind.CYBER_WAVE
		speed = 22.0
		hit_rad = 1.65
		dir = Vector3(facing_dir.x, 0.0, facing_dir.z).normalized()
	elif custom_kind >= 0:
		kind = custom_kind as CombatProjectile.ProjKind
		match kind:
			CombatProjectile.ProjKind.CYBER_WAVE:
				speed = 24.0
				hit_rad = 1.50
				dir = Vector3(facing_dir.x, 0.0, facing_dir.z).normalized()
			CombatProjectile.ProjKind.SHURIKEN:
				speed = 30.0
				hit_rad = 0.95
			CombatProjectile.ProjKind.LIGHT_BOLT:
				speed = 32.0
				hit_rad = 0.95
			CombatProjectile.ProjKind.FIRE_BALL:
				speed = 25.0
				hit_rad = 1.15
			CombatProjectile.ProjKind.ICE_SPEAR:
				speed = 27.0
				hit_rad = 1.00
			CombatProjectile.ProjKind.TORNADO_MINI:
				speed = 21.0
				hit_rad = 1.35
			CombatProjectile.ProjKind.SONIC_WAVE:
				speed = 30.0
				hit_rad = 1.05
	elif style_id == CharacterStyleData.StyleId.SPY:
		kind = CombatProjectile.ProjKind.SPY_KUNAI
		speed = 26.0
		hit_rad = 0.85

	projectiles_parent.add_child(proj)
	proj.global_position = spawn_pos
	var eff_acc_id := get_effective_skill_accessory_id()
	var eff_move_id := str(_active_move.get("id", ""))
	if eff_move_id == "" and _special_mode != "":
		eff_move_id = _special_mode
	var eff_style := str(_active_move.get("vfx_style", ""))
	if eff_style == "" and eff_acc_id >= 0:
		eff_style = CombatProjectile.resolve_hero_vfx_style(eff_acc_id, kind, eff_move_id, is_awakened)
	proj.setup({
		"kind": kind,
		"owner": self,
		"hero_acc_id": eff_acc_id,
		"move_id": eff_move_id,
		"is_awakened": is_awakened,
		"velocity": dir * (speed * PROJ_SPEED_SCALE),
		"gravity": 0.0,
		"damage": _active_move.get("damage", 5.0),
		"kb_horiz": _active_move.get("kb_horiz", 10.0),
		"kb_vert": _active_move.get("kb_vert", 3.0),
		"hitstun": _active_move.get("hitstun", 0.48),
		"hit_radius": hit_rad,
		"is_strong_mp": _active_move.get("is_strong_mp", false),
		"gains_mp": false,
		"breaks_guard": bool(_active_move.get("breaks_guard", false)),
		"causes_knockdown": bool(_active_move.get("causes_knockdown", false)),
		"opens_chase": bool(_active_move.get("opens_chase", false)),
		"hit_reaction_kind": str(_active_move.get("hit_reaction_kind", "")),
		"vfx_style": eff_style,
		"color": _active_move.get("fx_color", Color.WHITE),
		"lifetime": 1.4,
	})

func _record_combo_hit_damage(dmg_dealt: float) -> void:
	if dmg_dealt <= 0.0:
		return
	combo_total_damage += dmg_dealt
	combo_max_damage = maxf(combo_max_damage, combo_total_damage)
	_hud_dirty = true

func on_attack_landed(is_strong_mp: bool, target: FighterBase, opens_chase: bool, allow_mp_gain: bool = true, from_projectile: bool = false, was_guarded: bool = false, is_down_hit_mp: bool = false) -> void:
	_attack_landed_this_move = true
	_last_hit_was_guarded = was_guarded
	mp_noncombat_idle_sec = 0.0
	is_mp_decaying = false
	if is_instance_valid(target) and not target.is_dead_or_respawning:
		_last_attack_target = target
	if not was_guarded and not from_projectile:
		_just_frame_hit_elapsed = 0.0

	var move_id: String = str(_active_move.get("id", ""))
	if not from_projectile and not was_guarded:
		if is_instance_valid(target) and (target.get_hit_state() == int(HitState.GROUND_BOUNCE) or bool(_active_move.get("causes_bounce", false))):
			_bounce_hit_landed_elapsed = 0.0
		if move_id == "d_c" and body_morph_id in [BODY_MORPH.BODY_AGILE, BODY_MORPH.BODY_BALANCED]:
			_combo_kind = "c"
			_combo_step = 1
			_combo_reset_timer = 1.08
		if body_morph_id == BODY_MORPH.BODY_HEAVY and move_id == "d_x":
			_jw_after_dx_timer = 0.55
		if not was_guarded and body_morph_id == BODY_MORPH.BODY_AGILE:
			if move_id == "air_c":
				_air_c_chain_step = 1
				_air_rejump_window_timer = 0.45
			elif move_id == "air_c2":
				_air_c_chain_step = 2
				_air_rejump_window_timer = 0.45
			elif move_id == "air_x_bridge":
				_air_x_bridge_landed = true
				_air_rejump_window_timer = 0.45
			elif move_id == "air_c3":
				_air_post_x_c_used = true
				_air_rejump_window_timer = 0.48
			elif move_id == "jw_agile_air_upper":
				_jw_air_xc_landed = true
				_air_rejump_window_timer = 0.52

	var is_special_mv := (
		bool(_active_move.get("is_special_skill", false))
		or bool(_active_move.get("awakened_skill", false))
		or move_id.begins_with("a_")
		or move_id.begins_with("z_")
		or move_id.begins_with("d_z_")
		or move_id.begins_with("j_z_")
		or move_id.begins_with("awk_")
		or move_id == "guard_counter"
		or move_id == "mp_misfire"
	)
	var is_basic_move := bool(_active_move.get("gains_mp", state == State.THROW_RECOVERY)) and not is_special_mv
	var can_grant_mp := allow_mp_gain and (not from_projectile) and (not _mp_gained_this_move) and is_basic_move
	if can_grant_mp:
		_mp_gained_this_move = true
		var gain := (GUARD_PRESSURE_MP_GAIN if was_guarded else (STRONG_HIT_MP_GAIN if (is_strong_mp or is_down_hit_mp) else ATTACK_HIT_MP_GAIN)) * pve_mp_on_hit_mult
		if is_instance_valid(target) and target._victim_combo_ext_used:
			gain *= POST_EXT_ATTACK_MP_MULT
		mp = minf(max_mp, mp + gain)
		if (get_effective_skill_accessory_id() == CharacterStyleData.AccessoryId.LOL_YASUO or str(decoupled_skill_slots.get("a_s", "")) == "a_s_yasuo_q3") and not from_projectile and not was_guarded and move_id in ["c1", "c2", "d_c", "air_c"]:
			_yasuo_q_stacks = mini(2, _yasuo_q_stacks + 1)
			_yasuo_q_timer = 6.0
			if _yasuo_q_stacks == 2 and is_instance_valid(vfx_parent):
				VfxHelper.spawn_shockwave_ring(vfx_parent, global_position + Vector3(0.0, 0.25, 0.0), Color(0.24, 0.92, 1.0), 0.35, 2.4, 0.22)
				var yq_txt := "폭풍 검기 장전!" if (body_morph_id != "" or _has_rig_body_morph()) else "Q2 질풍 장전!"
				VfxHelper.spawn_floating_text(vfx_parent, global_position + Vector3(0.0, 2.15, 0.0), yq_txt, Color(0.24, 0.92, 1.0), 0.9)

	# Note: Awakening gauge NEVER charges from landing attacks — only from taking hits / guarding!

	# Increment live combo counter
	_hit_combo_count += 1
	_hit_combo_timer = 1.7
	combo_updated.emit(_hit_combo_count, _active_move.get("label", ""))

	if opens_chase and is_instance_valid(target) and not target.is_dead_or_respawning:
		_chase_target = target
		_chase_window_timer = 0.90
		if move_id.begins_with("x") or move_id == "charge_break":
			_chase_kind = "x"
			if move_id == "x_chase_1":
				_chase_step = 1
			else:
				_chase_step = 0
		else:
			_chase_kind = "c"
			_chase_step = 0

	stats_changed.emit()

func receive_hit(
	attacker: FighterBase,
	damage: float,
	kb_dir: Vector3,
	kb_horiz: float,
	kb_vert: float,
	hitstun: float,
	fx_color: Color,
	breaks_guard: bool = false,
	causes_knockdown: bool = false,
	opens_chase: bool = false,
	causes_bounce: bool = false,
	bounce_vy: float = 8.0,
	is_ranged_or_aoe: bool = false,
	override_hit_react: String = ""
) -> bool:
	if is_dead_or_respawning or is_invincible() or (_victim_ips_kd_forced and state == State.STUNNED):
		return false
	if active_emote_id != "":
		cancel_emote()

	# The move that caused this hit. A ranged/AoE hit (projectile, thrown bomb/bat, boss telegraph) can land after the
	# attacker's attack already ended; attacker._active_move then only holds the last finished melee move, so ignore it.
	var atk_mv_live := is_instance_valid(attacker) and (attacker.state == State.ATTACK or not is_ranged_or_aoe)
	var atk_mv: Dictionary = attacker._active_move if atk_mv_live else {}
	var atk_sm: String = attacker._special_mode if atk_mv_live else ""

	# Strict 5-State OTG Pickup Gate: ONLY allow 1 OTG hit during DOWNED_OTG_PICKUP from an otg_capable move!
	# HARD_KNOCKDOWN is 100% OTG-immune and transitions cleanly to invulnerable wakeup.
	var is_down_hit := false
	var down_otg_mode := ""
	if state == State.DOWNED or _down_hit_recovery:
		if state != State.DOWNED or hit_state != HitState.DOWNED_OTG_PICKUP or _down_otg_used or _otg_window_timer <= 0.0 or _down_hit_recovery:
			return false
		var atk_otg_ok := false
		if is_instance_valid(attacker) and not atk_mv.is_empty():
			atk_otg_ok = bool(atk_mv.get("otg_capable", false)) or bool(atk_mv.get("hits_downed", false))
			down_otg_mode = str(atk_mv.get("otg_mode", "crush" if bool(atk_mv.get("ground_slam_crush", false)) else "lift"))
		elif is_ranged_or_aoe:
			atk_otg_ok = true
			down_otg_mode = "crush"
		if not atk_otg_ok:
			return false
		_down_otg_used = true
		_otg_window_timer = 0.0
		is_down_hit = true
		_force_hard_kd_on_land = true
		if down_otg_mode == "crush":
			_down_hit_recovery = true
			wakeup_invincible_timer = maxf(wakeup_invincible_timer, 0.25)
		else:
			_down_hit_recovery = false

	if is_instance_valid(attacker):
		_last_attacker = attacker

	var flat_dir := Vector3(kb_dir.x, 0.0, kb_dir.z).normalized()
	if flat_dir.length_squared() < 0.001:
		flat_dir = Vector3.FORWARD

	# Directional front-180 guard check (back attacks & Guard Break shatter guard; command grabs bypass guard!)
	var atk_ignores_guard := is_instance_valid(attacker) and bool(atk_mv.get("ignores_guard", false))
	var was_guard_state := (state == State.GUARD) and (not atk_ignores_guard)
	if atk_ignores_guard and state == State.GUARD:
		guard_shield.visible = false
	var is_guarding := false
	var is_back_hit := false
	var is_guard_broken := false
	if was_guard_state:
		if breaks_guard:
			is_guard_broken = true
		elif is_ranged_or_aoe:
			if facing_dir.dot(-flat_dir) >= -0.05:
				is_guarding = true
			else:
				is_back_hit = true
		elif is_instance_valid(attacker):
			var to_atk := attacker.global_position - global_position
			to_atk.y = 0.0
			if to_atk.length_squared() < 0.001 or facing_dir.dot(to_atk.normalized()) >= -0.05:
				is_guarding = true
			else:
				is_back_hit = true
		else:
			is_guarding = true

	var atk_id_now := attacker.get_instance_id() if is_instance_valid(attacker) else -1
	var atk_seq_now := attacker._attack_cast_seq if (is_instance_valid(attacker) and attacker.state == State.ATTACK and not atk_mv.is_empty()) else -1
	var same_cast_subhit := false
	if not is_guarding and not is_down_hit and atk_id_now != -1 and atk_seq_now > 0:
		same_cast_subhit = (_last_ips_attacker_id == atk_id_now and _last_ips_cast_seq == atk_seq_now)
		if not same_cast_subhit:
			_last_ips_attacker_id = atk_id_now
			_last_ips_cast_seq = atk_seq_now

	# Awakening charges ONLY from taking hits / blocking attacks (0.65x guarded, 1.55x unguarded), 1/round cap (disabled in 3-Body mode)
	if body_morph_id == "" and not is_awakened and not awakening_used_this_round and not training_infinite_mp:
		var awk_mult := 0.65 if is_guarding else 1.55
		awakening_gauge = minf(100.0, awakening_gauge + damage * awk_mult * pve_awk_gain_mult)

	# Guard Gauge depletion while blocking (triggers GUARD CRUSH at 0!)
	if is_guarding:
		if training_infinite_mp:
			mp = max_mp
		else:
			mp = minf(max_mp, mp + GUARD_TAKEN_MP_GAIN)
		guard_hp = maxf(0.0, guard_hp - damage * 1.45)
		_update_guard_shield_visual()
		if guard_hp <= 0.0:
			var crush_dmg := damage * 0.25 * pve_incoming_dmg_mult
			if boss_hit_hook.is_valid():
				var bres_gc: Dictionary = boss_hit_hook.call(crush_dmg, true, false)
				if bool(bres_gc.get("invulnerable", false)):
					return false
				if bres_gc.has("boss_state"):
					hp = float((bres_gc["boss_state"] as Dictionary).get("hp", hp))
				else:
					hp = maxf(0.0, hp - crush_dmg)
			else:
				hp = maxf(0.0, hp - crush_dmg)
			_trigger_guard_crush(flat_dir, kb_horiz * 0.25, attacker)
			if hp <= 0.0:
				_trigger_death("K.O.!")
			return true
	elif training_infinite_mp:
		mp = max_mp
	else:
		var is_legacy_ult_no_def_mp := is_instance_valid(attacker) and attacker.body_morph_id == "" and (atk_sm == "flame_rush" or str(atk_mv.get("id", "")).begins_with("z_"))
		var def_mp_gain := 0.0 if is_legacy_ult_no_def_mp else HIT_TAKEN_MP_GAIN
		if same_cast_subhit:
			def_mp_gain = minf(def_mp_gain * HIT_TAKEN_SUBHIT_MP_MULT, maxf(0.0, HIT_TAKEN_MAX_MP_PER_CAST - _victim_cast_mp_gain_accum))
		else:
			_victim_cast_mp_gain_accum = 0.0
		_victim_cast_mp_gain_accum += def_mp_gain
		mp = minf(max_mp, mp + def_mp_gain)

	var atk_move_id: String = str(atk_mv.get("id", "")) if is_instance_valid(attacker) else ""
	var is_awk_atk: bool = is_instance_valid(attacker) and bool(atk_mv.get("awakened_skill", false))
	var atk_hitstop_bonus: float = float(atk_mv.get("hitstop_bonus", 0.0)) if is_instance_valid(attacker) else 0.0
	var is_finisher_move: bool = atk_move_id in ["c5", "x3", "c_chase", "x_chase", "x_chase_2", "charge_break"] or (atk_move_id == "c4" and is_instance_valid(attacker) and attacker.accessory_id < 0 and attacker.style_cfg.get("c_combo", []).size() == 4)
	var is_ultimate_move: bool = atk_move_id.begins_with("z_") or atk_move_id.begins_with("awk_z_") or (is_awk_atk and str(atk_mv.get("awakened_slot", "")) == "a_x") or (is_instance_valid(attacker) and (bool(atk_mv.get("is_ultimate", false)) or atk_sm.ends_with("_zxc") or atk_sm.begins_with("mypage_zxc_"))) or damage >= 12.5
	var is_heavy: bool = is_guard_broken or causes_knockdown or is_finisher_move or is_ultimate_move or is_awk_atk or (damage >= 4.0 or kb_horiz >= 10.0 or kb_vert >= 5.0)
	var is_3body_combo: bool = (attacker.body_morph_id != "") if is_instance_valid(attacker) else (body_morph_id != "")
	var atk_causes_screw: bool = is_instance_valid(attacker) and bool(atk_mv.get("causes_screw", false))
	var atk_can_wall_splat: bool = is_instance_valid(attacker) and bool(atk_mv.get("can_wall_splat", false))
	_can_wall_splat_this_hit = atk_can_wall_splat

	var was_frozen := false
	var was_freeze_chip := false
	if freeze_timer > 0.0 and not is_guarding:
		_freeze_hit_count += 1
		var should_shatter := (
			is_guard_broken or is_ultimate_move or is_heavy or causes_knockdown or is_awk_atk
			or atk_move_id.begins_with("a_") or atk_move_id.begins_with("d_x")
			or atk_move_id.begins_with("air_x") or atk_move_id.begins_with("x")
			or atk_move_id == "cx_branch"
			or _freeze_hit_count >= FREEZE_SHATTER_MAX_HITS
		)
		if should_shatter:
			was_frozen = true
			freeze_timer = 0.0
			_freeze_hit_count = 0
			_freeze_immunity_timer = FREEZE_IMMUNITY_DURATION
			causes_knockdown = true
			kb_horiz = maxf(kb_horiz, 15.5)
			kb_vert = maxf(kb_vert, 5.6)
			if sd_rig:
				sd_rig.set_frozen(false)
			VfxHelper.spawn_gpu_particles(vfx_parent, global_position + Vector3(0.0, 1.0, 0.0), Color(0.62, 0.96, 1.0), 18, 8.5, 0.35, 0.11)
		else:
			was_freeze_chip = true
	var is_critical: bool = is_guard_broken or is_back_hit or was_frozen or (is_instance_valid(attacker) and attacker.is_awakened and (is_finisher_move or is_ultimate_move or damage >= 9.5))

	var dmg_mult := 0.2 if is_guarding else (1.15 if is_back_hit else ((1.0 if (is_instance_valid(attacker) and bool(atk_mv.get("hits_downed", false))) else 0.75) if is_down_hit else 1.0))
	if is_down_hit and not is_guarding and is_instance_valid(attacker) and bool(atk_mv.get("hits_downed", false)):
		VfxHelper.spawn_floating_text(vfx_parent, global_position + Vector3(0.0, 2.15, 0.0), "땅긁!! (OTG SLAM!)", Color(1.0, 0.62, 0.14), 0.95)
	if was_frozen:
		dmg_mult *= 1.15
	var stat_scale := (attacker.get_str_mult() if is_instance_valid(attacker) else 1.0) * get_def_mult()
	var jf_empowered := false
	var jf_bonus_dmg := 0.0
	if not is_guarding and is_instance_valid(attacker) and bool(atk_mv.get("_just_frame_empowered", false)):
		jf_empowered = true
		if not attacker._just_frame_hit_bonus_consumed:
			attacker._just_frame_hit_bonus_consumed = true
			jf_bonus_dmg = JUST_FRAME_BONUS_DAMAGE
	var final_dmg := damage * dmg_mult * (1.0 if is_guarding else stat_scale * pve_incoming_dmg_mult)
	var custom_kb_m := float(style_cfg.get("kb_taken_mult", 1.0)) if body_morph_id != "" else 1.0
	var final_kbh := kb_horiz * (0.15 if is_guarding else (0.65 if is_down_hit else 1.0)) * (attacker.pve_kb_mult if is_instance_valid(attacker) else 1.0) * custom_kb_m
	var final_kbv := kb_vert * (0.1 if is_guarding else 1.0) * lerpf(1.0, custom_kb_m, 0.5)
	if not is_guard_broken and not was_frozen and kb_horiz < 25.0:
		if is_ultimate_move or kb_horiz >= 20.0:
			final_kbh *= 0.96
			final_kbv *= 0.92
		elif is_finisher_move or causes_knockdown or kb_horiz >= 12.0:
			final_kbh *= 0.84
			final_kbv *= 0.88
		else:
			final_kbh *= GLOBAL_KB_HORIZ_SCALE
			final_kbv *= GLOBAL_KB_VERT_SCALE
	if was_frozen:
		final_kbh = maxf(final_kbh, 15.5)
		final_kbv = maxf(final_kbv, 5.6)
	if is_down_hit:
		final_kbv = maxf(final_kbv, 5.8)

	var victim_grounded_now := is_grounded_for_hit_reaction()

	# 3-Way Combo Scaling (Damage Proration + Tier Hard Cap + Juggle Lift/Gravity + Pushback) vs Legacy 5-Hit IPS!
	var ips_forced_kd := false
	var ips_stun_scale := 1.0
	if not is_guarding and not is_down_hit:
		if is_instance_valid(attacker):
			var mv_mp_cost := float(atk_mv.get("mp_cost", 0.0))
			var is_true_ult := is_awk_atk or atk_move_id.begins_with("z_") or atk_move_id.begins_with("awk_z_") or mv_mp_cost >= 28.0
			var spent_mp := is_true_ult or bool(atk_mv.get("is_special_skill", false)) or mv_mp_cost > 0.0 or attacker._last_mp_spent_amount > 0.0
			if is_true_ult:
				_victim_combo_tier_cap = maxf(_victim_combo_tier_cap, COMBO_MAX_DAMAGE_WITH_ULT)
				_hit_by_ultimate_lock = true
			elif spent_mp:
				_victim_combo_tier_cap = maxf(_victim_combo_tier_cap, COMBO_MAX_DAMAGE_WITH_MP)
		var eff_combo_idx := maxi(0, _victim_combo_hits - (1 if jf_empowered else 0))
		var next_combo_hits := _victim_combo_hits + (0 if same_cast_subhit else 1)
		if is_3body_combo:
			var pr_idx := mini(eff_combo_idx, COMBO_DAMAGE_PRORATION.size() - 1)
			var pr_mult := float(COMBO_DAMAGE_PRORATION[pr_idx])
			if _victim_jw_bounce_count >= 1 and _victim_post_ext_hits <= 3:
				# High-return post-bounce follow-up floor so punishing GROUND_BOUNCE feels rewarding!
				pr_mult = maxf(pr_mult, 0.72)
			final_dmg = final_dmg * pr_mult + jf_bonus_dmg
			ips_stun_scale = clampf(1.0 - float(eff_combo_idx) * 0.06, 0.52, 1.0)
			ips_forced_kd = (next_combo_hits >= 12) or (_victim_combo_elapsed >= COMBO_MAX_DURATION_SEC)
			var is_pve_fight := boss_hit_hook.is_valid() or (is_instance_valid(attacker) and attacker.pve_damage_hook.is_valid())
			if not is_pve_fight and (_victim_combo_damage_accum + final_dmg >= _victim_combo_tier_cap - 0.001):
				final_dmg = maxf(0.0, _victim_combo_tier_cap - _victim_combo_damage_accum)
				ips_forced_kd = true
			_victim_combo_damage_accum += final_dmg
			if not victim_grounded_now and final_kbv > 0.0 and not atk_causes_screw:
				final_kbv *= _get_juggle_lift_mult()
			if not causes_knockdown and not causes_bounce and not atk_causes_screw and not atk_can_wall_splat and kb_horiz < 10.0:
				var pb := _get_combo_pushback_params()
				final_kbh = final_kbh * pb.x + pb.y
			if is_against_arena_wall(flat_dir) and (_victim_combo_hits >= 4 or (_victim_combo_ext_used and _victim_post_ext_hits >= 1)) and is_instance_valid(attacker):
				var recoil_spd := clampf(2.0 + float(maxi(_victim_combo_hits - 3, _victim_post_ext_hits)) * 0.90, 2.0, 5.5)
				attacker.knockback_vel -= flat_dir * recoil_spd
		else:
			var ips_idx := mini(eff_combo_idx, IPS_DAMAGE_PRORATION.size() - 1)
			final_dmg = final_dmg * float(IPS_DAMAGE_PRORATION[ips_idx]) + jf_bonus_dmg
			ips_stun_scale = clampf(1.0 - float(eff_combo_idx) * 0.12, 0.45, 1.0)
			ips_forced_kd = (next_combo_hits >= IPS_MAX_HITS) or (_victim_stun_accum > IPS_MAX_STUN_ACCUM)
		if ips_forced_kd and not was_frozen:
			causes_knockdown = true
			causes_bounce = false
			opens_chase = false
			if kb_horiz < 15.0:
				final_kbh = clampf(maxf(final_kbh, 5.8), 5.8, 7.6)
			final_kbv = maxf(final_kbv, 3.8)
			_victim_ips_kd_forced = true
	elif not is_guarding and jf_bonus_dmg > 0.0:
		final_dmg += jf_bonus_dmg

	# HIT-01 Contract: Grounded 1-knee-down kneel ONLY when victim is ACTUALLY ON A FLOOR/PLATFORM/STAIR (NEVER mid-air, ZERO world-Y hardcoding!)
	var is_kneel_hit := (
		victim_grounded_now
		and not is_guarding
		and not is_down_hit
		and not ips_forced_kd
		and not was_frozen
		and (
			override_hit_react == "kneel"
			or (is_instance_valid(attacker) and (bool(atk_mv.get("kneel_stagger", false)) or str(atk_mv.get("fighter_hit_reaction", "")) == "kneel" or str(atk_mv.get("ground_reaction", "")) == "kneel"))
		)
	)
	if is_kneel_hit:
		causes_knockdown = false
		final_kbh = minf(final_kbh, 0.55)
		final_kbv = 0.0

	var is_pve_crit := false
	if not is_guarding and is_instance_valid(attacker) and attacker.pve_damage_hook.is_valid():
		var is_air_atk := (not attacker.is_on_floor() or attacker.state == State.CHASE_DASH or atk_move_id.begins_with("air_") or atk_move_id.begins_with("j_z_") or atk_move_id.begins_with("awk_j_z_") or atk_move_id.ends_with("_chase"))
		var is_spec_atk := is_ultimate_move or atk_move_id.begins_with("a_") or atk_move_id.begins_with("awk_") or attacker.is_awakened
		var is_cnt_atk := (atk_move_id == "guard_counter")
		var calc: Dictionary = attacker.pve_damage_hook.call(final_dmg, self, is_air_atk, is_spec_atk, is_cnt_atk)
		final_dmg = float(calc.get("damage", final_dmg))
		is_pve_crit = bool(calc.get("is_crit", false))
		if is_pve_crit:
			is_critical = true
		var heal_amt := float(calc.get("lifesteal_heal", 0.0))
		if heal_amt > 0.0 and not attacker.is_dead_or_respawning:
			attacker.hp = minf(attacker.max_hp, attacker.hp + heal_amt)
			attacker.stats_changed.emit()

	if boss_hit_hook.is_valid():
		var bres: Dictionary = boss_hit_hook.call(final_dmg, is_heavy or is_ultimate_move or is_guard_broken, is_guarding)
		if bool(bres.get("invulnerable", false)):
			VfxHelper.spawn_floating_text(vfx_parent, global_position + Vector3(0.0, 2.2, 0.0), "각성 전환 무적!", Color(1.0, 0.78, 0.22), 0.95)
			return false
		if not is_guarding and bres.has("applied_damage"):
			final_dmg = float(bres["applied_damage"])

	# Z+XC Ground Ultimate Hyper-Armor (absorbs stun/knockback while casting ultimates, takes 70% chip damage)
	if not is_guarding and not is_down_hit and not ips_forced_kd and state == State.ATTACK and bool(_active_move.get("hyper_armor", false)):
		var ha_dmg := final_dmg * 0.70
		var ha_raw := ha_dmg
		if pve_shield_hp > 0.0:
			var ha_abs := minf(pve_shield_hp, ha_dmg)
			pve_shield_hp -= ha_abs
			ha_dmg -= ha_abs
		hp = maxf(0.0, hp - ha_dmg)
		if is_instance_valid(attacker):
			attacker._record_combo_hit_damage(ha_raw)
		if damage_taken_hook.is_valid() and ha_dmg > 0.0:
			damage_taken_hook.call(ha_dmg)
		var ha_pos := global_position + Vector3(0.0, 1.0, 0.0)
		VfxHelper.spawn_hit_sparks(vfx_parent, ha_pos, Color(1.0, 0.85, 0.25), 10, 2.2)
		VfxHelper.spawn_floating_text(vfx_parent, global_position + Vector3(0.0, 2.2, 0.0), "HYPER ARMOR!", Color(1.0, 0.85, 0.25), 0.85)
		SfxHelper.play(vfx_parent, "guard", -7.0, 1.15)
		stats_changed.emit()
		if hp <= 0.0:
			_trigger_death("K.O.!")
		return true

	var allow_sa_boss := (not boss_hit_hook.is_valid()) or (state != State.STUNNED)
	if allow_sa_boss and not is_guarding and not is_guard_broken and not causes_knockdown and not is_down_hit and not ips_forced_kd and damage < 4.0 and not is_heavy:
		if is_awakened and (accessory_id == CharacterStyleData.AccessoryId.OP_KAIDO or state == State.ATTACK):
			# Hell Kite / Awakening Super Armor against weak pokes (< 4.0): no stun or knockback!
			var sa_dmg := final_dmg * 0.75
			if is_instance_valid(attacker) and attacker.pve_damage_hook.is_valid():
				var sa_calc: Dictionary = attacker.pve_damage_hook.call(sa_dmg, self, false, attacker.is_awakened, false)
				sa_dmg = float(sa_calc.get("damage", sa_dmg))
			var sa_raw := sa_dmg
			if pve_shield_hp > 0.0:
				var sa_abs := minf(pve_shield_hp, sa_dmg)
				pve_shield_hp -= sa_abs
				sa_dmg -= sa_abs
			hp = maxf(0.0, hp - sa_dmg)
			if is_instance_valid(attacker):
				attacker._record_combo_hit_damage(sa_raw)
			if damage_taken_hook.is_valid() and sa_dmg > 0.0:
				damage_taken_hook.call(sa_dmg)
			var sa_pos := global_position + Vector3(0.0, 1.0, 0.0)
			VfxHelper.spawn_hit_sparks(vfx_parent, sa_pos, Color(0.35, 0.92, 1.0), 8, 2.0)
			VfxHelper.spawn_floating_text(vfx_parent, global_position + Vector3(0.0, 2.15, 0.0), "SUPER ARMOR!", Color(0.35, 0.92, 1.0), 0.75)
			SfxHelper.play(vfx_parent, "guard", -8.0, 1.25)
			stats_changed.emit()
			if hp <= 0.0:
				_trigger_death("K.O.!")
			return true

	var shield_absorbed := 0.0
	if not is_guarding and pve_shield_hp > 0.0:
		shield_absorbed = minf(pve_shield_hp, final_dmg)
		pve_shield_hp -= shield_absorbed
		final_dmg -= shield_absorbed

	if is_guarding:
		hp = maxf(1.0, hp - final_dmg)
		_guard_counter_timer = GUARD_COUNTER_WINDOW
	else:
		hp = maxf(0.0, hp - final_dmg)
		if is_instance_valid(attacker):
			attacker._record_combo_hit_damage(final_dmg + shield_absorbed)
		if damage_taken_hook.is_valid() and final_dmg > 0.0:
			damage_taken_hook.call(final_dmg)

	if not is_guarding and pve_has_transcendent_crown and pve_crisis_cd <= 0.0 and hp > 0.0 and hp <= max_hp * 0.30:
		pve_crisis_cd = 45.0
		invincible_timer = maxf(invincible_timer, 1.5)
		mp = max_mp
		pve_shield_hp = maxf(pve_shield_hp, max_hp * 0.25)
		pve_max_shield_hp = maxf(pve_max_shield_hp, pve_shield_hp)
		VfxHelper.spawn_shockwave_ring(vfx_parent, global_position + Vector3(0.0, 0.6, 0.0), Color(1.0, 0.85, 0.22), 0.4, 4.8, 0.32)
		VfxHelper.spawn_floating_text(vfx_parent, global_position + Vector3(0.0, 2.5, 0.0), "초월 왕관! MP FULL + 실드", Color(1.0, 0.88, 0.25), 1.15)

	knockback_vel = flat_dir * final_kbh
	if final_kbv > 0.0:
		velocity.y = final_kbv
	elif final_kbv < 0.0 and not is_on_floor():
		velocity.y = final_kbv

	# #10 Phase 2: Exact 3D Contact-Point & Real 3D Strike Direction Computation!
	var victim_chest_world := global_position + Vector3(0.0, 0.98, 0.0)
	if sd_rig != null and sd_rig.has_method("get_attack_emit_transform"):
		var ch_xf := sd_rig.get_attack_emit_transform("chest")
		if ch_xf.origin.is_finite() and ch_xf.origin.distance_to(global_position) <= 2.4:
			victim_chest_world = ch_xf.origin
	var hit_pos := victim_chest_world - flat_dir * 0.22
	var strike_dir := flat_dir
	var use_martial_diet := false
	if is_instance_valid(attacker) and not is_ranged_or_aoe:
		use_martial_diet = (not is_guard_broken) and attacker._is_martial_diet_basic_move(atk_mv, atk_sm)
		var atk_sock := attacker._get_active_limb_socket_name(false)
		var atk_distal := attacker._get_attack_emit_transform(atk_sock).origin
		if attacker.sd_rig != null and attacker.sd_rig.has_method("get_limb_bone_pair_world"):
			var atk_pair: Array[Vector3] = attacker.sd_rig.get_limb_bone_pair_world(atk_sock)
			if atk_pair.size() >= 2 and atk_pair[1].is_finite():
				atk_distal = atk_pair[1]
		if atk_distal.is_finite() and atk_distal.distance_to(victim_chest_world) <= 3.6:
			var mid_contact := atk_distal.lerp(victim_chest_world, 0.50)
			var off_from_chest := mid_contact - victim_chest_world
			if off_from_chest.length() > 0.85:
				mid_contact = victim_chest_world + off_from_chest.normalized() * 0.85
			mid_contact.y = maxf(mid_contact.y, global_position.y + 0.14)
			hit_pos = mid_contact
		if attacker._trail_swing_vel_primary.is_finite() and attacker._trail_swing_vel_primary.length_squared() > 2.25:
			strike_dir = attacker._trail_swing_vel_primary.normalized()
		elif atk_distal.is_finite() and victim_chest_world.distance_squared_to(atk_distal) > 0.002:
			strike_dir = (victim_chest_world - atk_distal).normalized()
		elif attacker.facing_dir.length_squared() > 0.001:
			strike_dir = attacker.facing_dir.normalized()
	elif kb_dir.is_finite() and kb_dir.length_squared() > 0.001:
		strike_dir = kb_dir.normalized()
	# Semantic vertical momentum reinforcement for launchers & downward bounce slams
	if final_kbv >= 6.5 and strike_dir.y < 0.35:
		strike_dir = (strike_dir + Vector3(0.0, 0.72, 0.0)).normalized()
	elif (causes_bounce or final_kbv <= -4.0) and strike_dir.y > -0.25:
		strike_dir = (strike_dir + Vector3(0.0, -0.68, 0.0)).normalized()

	var impact_col := Color(0.3, 0.85, 1.0) if is_guarding else (Color(1.0, 0.82, 0.15) if is_guard_broken else fx_color)
	var vfx_ctrl_hit := _ensure_hit_state_vfx_binding()
	if is_guarding:
		if vfx_ctrl_hit != null:
			vfx_ctrl_hit.call("spawn_guard_impact", hit_pos, -flat_dir, clampf(guard_hp / maxf(max_guard_hp, 1.0), 0.0, 1.0), false)
		else:
			VfxHelper.spawn_hit_sparks(vfx_parent, hit_pos, Color(0.35, 0.9, 1.0), 6, 1.6, 0.16, flat_dir)
	else:
		if is_guard_broken and vfx_ctrl_hit != null:
			vfx_ctrl_hit.call("spawn_guard_impact", hit_pos, -flat_dir, 0.0, true)
		var heavy_tier := 2 if (is_guard_broken or is_ultimate_move or is_finisher_move) else (1 if is_heavy else 0)
		VfxHelper.spawn_directional_contact_impact(vfx_parent, hit_pos, strike_dir, impact_col, heavy_tier, false)
		if not use_martial_diet and body_morph_id == "":
			var atk_elem := attacker._resolve_move_vfx_element(atk_mv, atk_sm) if is_instance_valid(attacker) else "martial_impact"
			if atk_elem != "martial_impact":
				VfxHelper.spawn_elemental_hit_burst(vfx_parent, hit_pos, strike_dir, atk_elem, impact_col, is_heavy, is_guard_broken)

	if is_guarding:
		apply_hitstop(HITSTOP_GUARD, 0.025, flat_dir)
		if is_instance_valid(attacker):
			attacker.apply_hitstop(HITSTOP_GUARD * 0.85, 0.0)
		if camera_rig:
			camera_rig.add_shake(0.16)
		VfxHelper.spawn_damage_popup(vfx_parent, global_position, "GUARD!", Color(0.35, 0.88, 1.0))
		SfxHelper.play(vfx_parent, "guard", -6.0, randf_range(0.95, 1.08))
	else:
		state = State.STUNNED
		var was_bounce_juggle_victim := (not victim_grounded_now) or _bound_compress_timer > 0.0 or _bound_rebound_pending or _bounce_rebound_active
		# Clear any stale ground-bounce compression/rebound phase on fresh impact
		_bound_compress_timer = 0.0
		_bound_rebound_pending = false
		_bounce_rebound_active = false
		# Reset state watchdog on every fresh hit so multi-hit combos + ground bounce NEVER falsely trigger instant wakeup invul!
		_state_stuck_timer = 0.0
		_last_watched_state = int(State.STUNNED)
		var raw_stun := maxf(hitstun * (1.35 if is_guard_broken else 1.0) * ips_stun_scale, GUARD_CRUSH_STUN if is_guard_broken else 0.0)
		if was_freeze_chip and freeze_timer > 0.0:
			raw_stun = maxf(raw_stun, freeze_timer)
		if ips_forced_kd:
			raw_stun = clampf(raw_stun, 0.78, 1.05)
		if is_kneel_hit:
			var min_kn := float(atk_mv.get("min_kneel_stun", 0.88)) if is_instance_valid(attacker) else 0.88
			raw_stun = clampf(raw_stun, 0.72, maxf(0.88, min_kn))
		var standing_guard_crumple := (is_guard_broken and victim_grounded_now and not causes_knockdown and not ips_forced_kd and kb_horiz < 15.0)
		if standing_guard_crumple:
			raw_stun = maxf(raw_stun, 1.48)
			knockback_vel = flat_dir * minf(final_kbh, 1.15)
			velocity.y = 0.0
		var was_screw_sliding := (_screw_slide_timer > 0.0)
		if was_screw_sliding:
			_screw_slide_timer = 0.0
			_pending_screw_slide = false
			if not causes_knockdown and not ips_forced_kd:
				raw_stun = maxf(raw_stun, 0.74)
				velocity.y = maxf(velocity.y, 4.0)
		_hitstun_timer = raw_stun
		if not is_down_hit:
			if not same_cast_subhit:
				_victim_combo_hits += 1
				if _victim_combo_ext_used:
					_victim_post_ext_hits += 1
			_victim_stun_accum += raw_stun * (0.35 if same_cast_subhit else 1.0)

		# OTG Lift Pickup vs OTG Crush handling
		var is_otg_lift := (is_down_hit and down_otg_mode == "lift")
		if is_otg_lift:
			var lift_vy := clampf(float(atk_mv.get("otg_lift_vy", 8.6)) if is_instance_valid(attacker) else 8.6, 7.8, 9.6)
			velocity.y = lift_vy
			knockback_vel = flat_dir * minf(final_kbh, 1.2)
			causes_knockdown = false
			_pending_knockdown = true
			_force_hard_kd_on_land = true
			_air_takeoff_grace_frames = 2
			_hitstun_timer = maxf(_hitstun_timer, 0.92)
		elif is_down_hit:
			# OTG Crush slam: brief impact pop then forced HARD_KNOCKDOWN
			velocity.y = clampf(final_kbv, 4.8, 6.2)
			_pending_knockdown = true
			_force_hard_kd_on_land = true
			_air_takeoff_grace_frames = 2
			_hitstun_timer = maxf(_hitstun_timer, 0.65)
		else:
			var is_grounded_launcher := (
				not is_kneel_hit
				and not standing_guard_crumple
				and not causes_bounce
				and (
					(opens_chase and final_kbv >= 7.0)
					or (is_instance_valid(attacker) and str(atk_mv.get("hit_zone", "")) == "launcher" and final_kbv >= 7.0)
				)
			)
			if is_grounded_launcher and victim_grounded_now:
				# Calibrate launcher takeoff speed so ALL 3 body archetypes peak cleanly inside camera frame (1.9~2.4m)!
				velocity.y = clampf(final_kbv, AIRBORNE_LAUNCH_VY_MIN, AIRBORNE_LAUNCH_VY_MAX)
				_pending_knockdown = true
				_air_takeoff_grace_frames = 2
			elif was_bounce_juggle_victim or velocity.y >= 3.5:
				_pending_knockdown = true
				if victim_grounded_now and (velocity.y >= 3.5 or was_bounce_juggle_victim):
					_air_takeoff_grace_frames = 2
				if was_bounce_juggle_victim and not causes_knockdown and not causes_bounce and not ips_forced_kd and atk_move_id in ["c1", "c2", "d_c"]:
					# Keep bounced/airborne target aloft right in front of attacker so C1 -> C2 -> C3 connects cleanly!
					velocity.y = maxf(velocity.y, 8.2)
					knockback_vel = flat_dir * minf(final_kbh, 0.75)
					_hitstun_timer = maxf(_hitstun_timer, 0.88)
					_air_takeoff_grace_frames = 2
			else:
				_pending_knockdown = false if (is_kneel_hit or standing_guard_crumple or (was_screw_sliding and not causes_knockdown and not ips_forced_kd)) else (was_frozen or causes_knockdown or is_guard_broken or ips_forced_kd or kb_horiz >= 15.5)
			# Phase 6 Critical Fix: Heavy knockdowns (C3/X1/X2/DX) MUST open DOWNED_OTG_PICKUP (invincible=false, 0.90s window) when OTG is unused!
			var heavy_opens_otg_kd := is_instance_valid(attacker) and attacker.body_morph_id == BODY_MORPH.BODY_HEAVY and not _down_otg_used and not ips_forced_kd and not was_frozen
			if heavy_opens_otg_kd and causes_knockdown and kb_horiz < 15.5:
				_pending_knockdown = true
				_force_hard_kd_on_land = false
			elif was_frozen or causes_knockdown or ips_forced_kd or kb_horiz >= 15.5:
				_force_hard_kd_on_land = true

		_airborne_chase_grace_timer = AIRBORNE_LAUNCH_GRACE_SEC if (opens_chase and not ips_forced_kd and not was_frozen) else 0.0

		# Tekken Screw (Tornado Spin -> Feet-Up Slide, 1-Extension Gate!)
		if atk_causes_screw and not is_kneel_hit and not is_down_hit and not ips_forced_kd and not was_frozen:
			if not _victim_combo_ext_used:
				_consume_combo_extension("screw")
				var wk := clampf(float(style_cfg.get("kb_taken_mult", 1.0)), 0.75, 1.15)
				_screw_slide_dir = flat_dir
				knockback_vel = flat_dir * (SCREW_SPIN_HORIZ_SPEED * wk)
				velocity.y = -4.8 if global_position.y >= 0.95 else (1.8 if not victim_grounded_now else 4.2)
				_pending_screw_slide = true
				_pending_knockdown = false
				_pending_ground_bounce = false
				_hitstun_timer = maxf(_hitstun_timer, 1.18)
				override_hit_react = "screw_spin"
				SfxHelper.play(self, "screw_spin", -4.5)
				VfxHelper.spawn_floating_text(vfx_parent, global_position + Vector3(0.0, 2.15, 0.0), "SCREW!! [연장 1/1]", Color(0.28, 0.96, 1.0), 0.95)
			else:
				causes_knockdown = true
				_pending_knockdown = true
				_force_hard_kd_on_land = true
				velocity.y = maxf(velocity.y, 3.6)
				knockback_vel = flat_dir * maxf(final_kbh, 6.2)

		# Ground Bounce handling (2-Stage: Phase A 0.065s floor compression -> Phase B 1.45~1.75m readable rebound -> 0-frame DOWNED on land!):
		var triggered_instant_bounce := false
		if is_3body_combo:
			var is_jw_atk := is_instance_valid(attacker) and JUNGWON_PROFILE.is_jungwon(attacker)
			var jw_second_ok := is_jw_atk and _victim_jw_bounce_count == 1 and is_instance_valid(attacker) and bool(atk_mv.get("jw_mp_second_bounce", false))
			var air_d_spike := (not is_jw_atk) and (atk_move_id == "morph_bal_charge_bounce") and (not victim_grounded_now) and (not is_guard_broken) and (final_kbv <= -5.0)
			var wants_3body_bounce := causes_bounce or air_d_spike
			var allow_3body_bounce := (
				wants_3body_bounce
				and not is_kneel_hit
				and not is_down_hit
				and not ips_forced_kd
				and not was_frozen
				and not atk_causes_screw
				and ((not _victim_combo_ext_used) or jw_second_ok)
			)
			if wants_3body_bounce and not allow_3body_bounce and not is_kneel_hit and not is_down_hit:
				causes_bounce = false
				causes_knockdown = true
				_pending_knockdown = true
				_force_hard_kd_on_land = true
				_pending_ground_bounce = false
				velocity.y = maxf(velocity.y, 3.6)
				_air_takeoff_grace_frames = 2
				knockback_vel = flat_dir * maxf(final_kbh, 5.8)
			elif allow_3body_bounce:
				if jw_second_ok:
					_victim_jw_bounce_count = 2
					_victim_post_ext_hits = 0
					_ground_bounce_done = false
					# 2nd MP bounce locks OTG to strictly prevent 2-bounce + OTG infinite loops!
					_down_otg_used = true
					_force_hard_kd_on_land = true
				else:
					_victim_jw_bounce_count = 1
					_consume_combo_extension("ground_bound")
				var target_bvy := clampf(bounce_vy, 9.2, 11.4)
				if is_on_floor() or victim_grounded_now:
					triggered_instant_bounce = true
					_ground_bounce_done = true
					_pending_ground_bounce = false
					# CRITICAL FIX: ALWAYS pending knockdown on bounce so untouched re-landing transitions immediately to DOWNED!
					_pending_knockdown = true
					_bound_compress_timer = BOUND_COMPRESS_HOLD_SEC
					_bound_rebound_pending = true
					_bound_rebound_vy = target_bvy
					velocity.y = 0.0
					_bound_escape_window_timer = BOUND_ESCAPE_WINDOW_SEC
					_airborne_chase_grace_timer = 0.40 if atk_move_id == "jw_heavy_cmd_grab" else 0.24
					_hitstun_timer = maxf(_hitstun_timer, 1.08)
					if atk_move_id != "jw_heavy_cmd_grab":
						# Strictly keep bounced target right in front of attacker (<=1.35 m/s) for intuitive follow-up!
						if is_instance_valid(attacker) and global_position.distance_to(attacker.global_position) > 1.35:
							knockback_vel = flat_dir * 0.15
						else:
							knockback_vel = flat_dir * minf(final_kbh, 0.85)
					if is_instance_valid(vfx_parent):
						VfxHelper.spawn_ground_slam_impact(vfx_parent, Vector3(global_position.x, global_position.y + 0.04, global_position.z), HIT_STATE_COLOR_BOUNCE, 0.96)
						SfxHelper.play(vfx_parent, "ground_bounce", -5.0, randf_range(0.96, 1.06))
				else:
					_pending_ground_bounce = true
					_ground_bounce_done = false
					_ground_bounce_vel_y = target_bvy
					velocity.y = minf(velocity.y, -13.5)
					knockback_vel = flat_dir * minf(final_kbh, 0.75)
					_pending_knockdown = true
					_airborne_chase_grace_timer = 0.24
					_hitstun_timer = maxf(_hitstun_timer, 1.08)
					if is_instance_valid(attacker) and global_position.distance_to(attacker.global_position) > 1.45:
						knockback_vel = flat_dir * 0.20
		else:
			if not is_kneel_hit and not is_down_hit and not _ground_bounce_done and (causes_bounce or final_kbv <= -1.5 or (is_finisher_move and final_kbv >= 4.0) or is_ultimate_move):
				var leg_bvy := clampf(bounce_vy, 9.0, 10.2)
				if is_on_floor() and (causes_bounce or final_kbv <= -1.5):
					triggered_instant_bounce = true
					_ground_bounce_done = true
					_pending_ground_bounce = false
					_pending_knockdown = true
					_bound_compress_timer = BOUND_COMPRESS_HOLD_SEC
					_bound_rebound_pending = true
					_bound_rebound_vy = leg_bvy
					velocity.y = 0.0
					_airborne_chase_grace_timer = maxf(_airborne_chase_grace_timer, 0.48)
					if is_instance_valid(vfx_parent):
						VfxHelper.spawn_ground_slam_impact(vfx_parent, Vector3(global_position.x, global_position.y + 0.04, global_position.z), HIT_STATE_COLOR_BOUNCE, 0.96)
						SfxHelper.play(vfx_parent, "ground_bounce", -5.0, randf_range(0.96, 1.06))
				else:
					_pending_ground_bounce = true
					_ground_bounce_vel_y = leg_bvy
					if causes_bounce and not is_on_floor():
						velocity.y = minf(velocity.y, -13.5)
						_pending_knockdown = true
						_airborne_chase_grace_timer = maxf(_airborne_chase_grace_timer, 0.55)

		# Wave 21: Crystal-clear launch readability cue when grounded launcher pops victim high for manual [V] chase!
		if not is_kneel_hit and not is_down_hit and not triggered_instant_bounce and opens_chase and velocity.y >= 9.0 and is_instance_valid(attacker) and attacker.body_morph_id != "" and attacker.is_on_floor():
			VfxHelper.spawn_rising_launch_vortex(vfx_parent, global_position, HIT_STATE_COLOR_AIRBORNE, 0.95)
			VfxHelper.spawn_floating_text(vfx_parent, global_position + Vector3(0.0, 2.20, 0.0), "띄웠다! [V] 추격!", HIT_STATE_COLOR_AIRBORNE, 0.88)

		if is_guard_broken:
			guard_hp = 0.0
			_is_guard_crushed = true
			_update_guard_shield_visual()
			VfxHelper.spawn_haki_lightning(vfx_parent, hit_pos, 3.6, 8, 0.40)
			VfxHelper.spawn_floating_text(vfx_parent, global_position + Vector3(0.0, 2.3, 0.0), "GUARD CRUSH!", Color(1.0, 0.32, 0.18), 1.45)
			guard_crushed.emit(self)
		_active_move = {}
		_special_mode = ""
		_chase_window_timer = 0.0
		_chase_target = null
		_guard_counter_timer = 0.0
		_release_grabbed_stun()
		# Contract HIT-01/02/03: Strict Grounded vs Airborne Semantic Reaction Mapping!
		var move_gnd_react := str(atk_mv.get("ground_reaction", "")) if is_instance_valid(attacker) else ""
		var move_air_react := str(atk_mv.get("air_reaction", "")) if is_instance_valid(attacker) else ""
		var move_hit_zone := str(atk_mv.get("hit_zone", "")) if is_instance_valid(attacker) else ""
		var react_kind: String
		if override_hit_react in ["screw_spin", "screw_slide", "escape_backflip", "escape_tech_stand"]:
			react_kind = override_hit_react
		elif triggered_instant_bounce:
			react_kind = "ground_bounce"
		elif is_otg_lift:
			react_kind = "launch"
		elif is_down_hit:
			react_kind = "knockback"
		elif is_kneel_hit:
			# 3-Body Mode uses crisp standing body_crumple (eliminates twisted LEG_KNEEL conflict on Mixamo clips!)
			react_kind = "body_crumple" if (body_morph_id != "" or is_3body_combo) else "kneel"
		elif not victim_grounded_now:
			# Airborne target: preserve juggle/airborne semantics (NEVER grounded kneel!)
			if velocity.y >= 4.0 or (opens_chase and final_kbv >= 2.8):
				react_kind = "launch"
			elif is_guard_broken or causes_knockdown or ips_forced_kd or final_kbh >= 6.0:
				react_kind = "knockback"
			elif move_air_react != "" and move_air_react != "kneel":
				react_kind = move_air_react
			else:
				react_kind = "air_hit"
		elif velocity.y >= 4.0 or (opens_chase and final_kbv >= 2.8):
			react_kind = "launch"
		elif is_guard_broken or causes_knockdown or ips_forced_kd or final_kbh >= 5.0:
			react_kind = "knockback"
		elif move_gnd_react != "" and move_gnd_react != "kneel":
			react_kind = move_gnd_react
		elif move_hit_zone == "body":
			react_kind = "body_crumple"
		elif move_hit_zone == "low":
			react_kind = "low_stagger"
		elif is_heavy or damage >= 4.2:
			react_kind = "heavy"
		else:
			react_kind = "light"
		var react_intensity := clampf((damage / 6.5) + (final_kbh / 18.0) * 0.45, 0.35, 1.8)
		if is_guard_broken:
			react_intensity = maxf(react_intensity, 1.35)
		elif triggered_instant_bounce:
			react_intensity = maxf(react_intensity, 1.25)
		elif is_heavy:
			react_intensity = maxf(react_intensity, 0.85)
		_apply_rig_hit_reaction(react_kind, Vector3.DOWN if triggered_instant_bounce else flat_dir, react_intensity)

		# Emit unified 5-state HitState transition signal for #10 VFX & #07 Motion!
		var new_hs: HitState = HitState.STAGGER
		var hs_sub: String = react_kind
		if triggered_instant_bounce:
			new_hs = HitState.GROUND_BOUNCE
			hs_sub = "ground_bounce"
		elif is_otg_lift:
			new_hs = HitState.AIRBORNE_LAUNCH
			hs_sub = "otg_lift"
		elif is_down_hit:
			new_hs = HitState.HARD_KNOCKDOWN
			hs_sub = "hard_knockdown"
		elif not victim_grounded_now or velocity.y >= 3.5 or react_kind == "launch":
			new_hs = HitState.AIRBORNE_LAUNCH
			hs_sub = "launch" if (velocity.y >= 7.0 or react_kind == "launch") else "air_hit"
		elif causes_knockdown or ips_forced_kd or final_kbh >= 10.0:
			new_hs = HitState.HARD_KNOCKDOWN
			hs_sub = "hard_knockdown"
		else:
			new_hs = HitState.STAGGER
			hs_sub = react_kind
		_enter_hit_state(new_hs, global_position if triggered_instant_bounce else hit_pos, Vector3.UP if triggered_instant_bounce else -flat_dir, hs_sub, {
			"bounce_vy": _bound_rebound_vy if triggered_instant_bounce else 0.0,
			"is_cap_forced": ips_forced_kd,
			"from_direct_hit": true,
			"tier": "crumple" if (is_guard_broken or react_kind in ["body_crumple", "kneel"]) else ("heavy" if is_heavy else "light"),
			"color": impact_col if new_hs == HitState.STAGGER else get_hit_state_color(int(new_hs)),
		})
		if vfx_ctrl_hit == null and sd_rig:
			sd_rig.trigger_hit_flash(0.055 if is_guard_broken else (0.048 if is_heavy else 0.038))

		# 5-tier fighting-game hitstop + victim micro-shake (~+-0.04m)!
		var stop_t: float
		var shake_amp: float
		if is_guard_broken or is_ultimate_move:
			stop_t = HITSTOP_ULTIMATE + atk_hitstop_bonus * 0.5
			shake_amp = 0.056
		elif is_finisher_move or (is_critical and is_heavy):
			stop_t = HITSTOP_FINISHER + atk_hitstop_bonus
			shake_amp = 0.046
		elif is_heavy:
			stop_t = 0.082 if use_martial_diet else (HITSTOP_HEAVY + atk_hitstop_bonus)
			shake_amp = 0.038
		else:
			stop_t = HITSTOP_LIGHT
			shake_amp = 0.026
		apply_hitstop(stop_t, shake_amp, flat_dir)
		if is_instance_valid(attacker):
			attacker.apply_hitstop(stop_t * 0.85, 0.0)

		if camera_rig:
			if use_martial_diet:
				camera_rig.add_shake(0.24 if is_heavy else 0.11)
				camera_rig.punch_impact(flat_dir, 0.72 if is_finisher_move else (0.54 if is_heavy else 0.30))
			else:
				camera_rig.add_shake(0.68 if is_guard_broken else (0.56 if is_ultimate_move else (0.46 if is_heavy else 0.18)))
				var punch_pow := 1.85 if (is_guard_broken or is_ultimate_move) else (1.35 if is_finisher_move else (1.0 if is_heavy else 0.48))
				camera_rig.punch_impact(flat_dir, punch_pow)
			if is_guard_broken:
				camera_rig.add_fov_punch(5.0)
				camera_rig.kick_fov(-4.0, 0.22)
				camera_rig.set_dramatic_focus(global_position, 0.42, 0.28)
				camera_rig.trigger_slowmo(0.28, 0.14)
			elif is_ultimate_move:
				camera_rig.add_fov_punch(4.5)
				camera_rig.kick_fov(-4.2, 0.22)
				camera_rig.set_dramatic_focus(global_position, 0.40, 0.26)
				if hp <= 0.0:
					camera_rig.trigger_impact_frame(1, fx_color, 0.075)
			elif is_finisher_move or is_critical or damage >= 10.5:
				camera_rig.add_fov_punch(3.4)
				camera_rig.kick_fov(-2.4, 0.15)
			elif is_heavy:
				camera_rig.add_fov_punch(2.6)
				camera_rig.kick_fov(-2.2, 0.14)
			else:
				camera_rig.kick_fov(-1.0, 0.09)
		var pop_txt := "-%d" % int(round(final_dmg))
		var pop_col := Color(1.0, 0.98, 0.92)
		if shield_absorbed > 0.5 and final_dmg <= 0.5:
			pop_txt = "SHIELD! (-%d)" % int(round(shield_absorbed))
			pop_col = Color(0.45, 0.88, 1.0)
		elif was_frozen:
			pop_txt = "ICE SHATTER! -%d" % int(round(final_dmg))
			pop_col = Color(0.58, 0.96, 1.0)
		elif is_guard_broken:
			pop_txt = "GUARD BREAK! -%d" % int(round(final_dmg))
			pop_col = Color(1.0, 0.85, 0.12)
		elif is_back_hit:
			pop_txt = "BACK! -%d" % int(round(final_dmg))
			pop_col = Color(1.0, 0.48, 0.12)
		elif is_down_hit:
			pop_txt = "DOWN HIT! -%d" % int(round(final_dmg))
			pop_col = Color(1.0, 0.42, 0.85)
		elif triggered_instant_bounce:
			pop_txt = "BOUNCE! -%d" % int(round(final_dmg))
			pop_col = Color(1.0, 0.82, 0.22)
		elif is_pve_crit:
			pop_txt = "CRIT! -%d" % int(round(final_dmg))
			pop_col = Color(1.0, 0.78, 0.14)
		elif is_heavy:
			pop_col = Color(1.0, 0.88, 0.22)
		VfxHelper.spawn_damage_popup(vfx_parent, global_position, pop_txt, pop_col)

		var combo_n := attacker._hit_combo_count if is_instance_valid(attacker) else 0
		if is_guard_broken:
			SfxHelper.play(vfx_parent, "guard_break", -3.5)
		elif is_critical or is_ultimate_move or is_finisher_move:
			SfxHelper.play(vfx_parent, "hit_critical", -4.5, randf_range(0.95, 1.06))
		elif is_heavy:
			SfxHelper.play(vfx_parent, "hit_heavy", -5.0, randf_range(0.93, 1.06))
		else:
			var light_pitch := 0.96 + minf(float(combo_n), 6.0) * 0.03 + randf_range(-0.02, 0.02)
			SfxHelper.play(vfx_parent, "hit_light", -7.5, light_pitch)

		if is_instance_valid(attacker):
			var to_atk := attacker.global_position - global_position
			to_atk.y = 0.0
			if to_atk.length_squared() > 0.001:
				facing_dir = to_atk.normalized()

	stats_changed.emit()

	if hp <= 0.0:
		_trigger_death("K.O.!")

	return true

func _trigger_death(reason: String) -> void:
	if is_dead_or_respawning:
		return
	is_dead_or_respawning = true
	state = State.DEAD
	stocks = maxi(0, stocks - 1)
	set_aim_visual(false)
	guard_shield.visible = false
	_clear_blade_trails()
	_release_grabbed_stun()
	if camera_rig:
		camera_rig.punch_impact(-facing_dir, 1.8)
		camera_rig.kick_fov(-4.5, 0.28)
		camera_rig.set_dramatic_focus(global_position, 0.50, 0.42)
	VfxHelper.spawn_anime_impact_frame(vfx_parent, Color(1.0, 0.65, 0.20), 0.075)
	VfxHelper.spawn_burst(vfx_parent, global_position + Vector3(0.0, 0.8, 0.0), Color(1.0, 0.75, 0.25), 0.5, 4.4, 0.45)
	VfxHelper.spawn_shockwave_ring(vfx_parent, global_position + Vector3(0.0, 0.8, 0.0), Color(1.0, 0.55, 0.15), 0.6, 5.5, 0.4)
	SfxHelper.play(vfx_parent, "ko", -4.0)
	stats_changed.emit()
	ko_or_ringout.emit(self, reason)

func _soft_lock_on(radius: float = SOFT_LOCK_RADIUS) -> void:
	var target := _find_enemy_in_direction(facing_dir, radius)
	if is_instance_valid(target):
		var to_t := target.global_position - global_position
		to_t.y = 0.0
		if to_t.length_squared() > 0.001:
			facing_dir = to_t.normalized()
			_update_visual_facing()

func _find_nearest_enemy(max_dist: float) -> FighterBase:
	var best: FighterBase = null
	var best_d := max_dist
	for node in get_tree().get_nodes_in_group("fighters"):
		if node == self or not is_instance_valid(node) or is_allied_with(node):
			continue
		var f := node as FighterBase
		if f == null or f.is_dead_or_respawning:
			continue
		var d := global_position.distance_to(f.global_position)
		if d <= best_d:
			best_d = d
			best = f
	return best

func _find_nearest_field_item(max_dist: float) -> FieldItem:
	var best: FieldItem = null
	var best_d := max_dist
	for node in get_tree().get_nodes_in_group("field_items"):
		if not is_instance_valid(node):
			continue
		var item := node as FieldItem
		if item == null:
			continue
		var d := Vector2(global_position.x - item.global_position.x, global_position.z - item.global_position.z).length()
		if d <= best_d and absf(global_position.y - item.global_position.y) <= 1.8:
			best_d = d
			best = item
	return best

func _pickup_item(item: FieldItem) -> void:
	held_item_type = item.item_type
	held_item_durability = item.durability
	item.queue_free()
	_rebuild_held_item_visual()
	VfxHelper.spawn_burst(vfx_parent, global_position + Vector3(0.0, 0.9, 0.0), Color(1.0, 0.92, 0.4), 0.25, 1.6, 0.16)
	stats_changed.emit()

func _start_throw_windup() -> void:
	state = State.THROW_WINDUP
	_state_timer = THROW_BRAKE_TIME
	_throw_target = _aim_locked_target if ((_is_aiming() or _aim_was_active) and is_instance_valid(_aim_locked_target) and not _aim_locked_target.is_dead_or_respawning) else null
	if is_instance_valid(_throw_target):
		var to_t := _throw_target.global_position - global_position
		to_t.y = 0.0
		if to_t.length_squared() > 0.001:
			facing_dir = to_t.normalized()
	VfxHelper.spawn_burst(vfx_parent, global_position + Vector3(0.0, 0.2, 0.0), Color(0.9, 0.9, 0.9), 0.2, 1.5, 0.14)

func _release_held_item_throw() -> void:
	if held_item_type == -1 or projectiles_parent == null:
		return

	var item_type_copy := held_item_type
	held_item_type = -1
	held_item_durability = 0
	_rebuild_held_item_visual()
	stats_changed.emit()

	var spawn_pos := global_position + Vector3(0.0, 1.1, 0.0) + facing_dir * 0.75
	var target_node: FighterBase = _throw_target if ((_is_aiming() or _aim_was_active) and is_instance_valid(_throw_target) and not _throw_target.is_dead_or_respawning) else (_aim_locked_target if ((_is_aiming() or _aim_was_active) and is_instance_valid(_aim_locked_target) and not _aim_locked_target.is_dead_or_respawning) else null)

	var proj := CombatProjectile.new()
	projectiles_parent.add_child(proj)
	proj.global_position = spawn_pos

	if item_type_copy == FieldItem.ItemType.POWER_BAT:
		var dir := facing_dir
		if is_instance_valid(target_node):
			dir = ((target_node.global_position + Vector3(0.0, 0.9, 0.0)) - spawn_pos).normalized()
		proj.setup({
			"kind": CombatProjectile.ProjKind.BAT_THROWN,
			"owner": self,
			"velocity": dir * (24.0 * PROJ_SPEED_SCALE),
			"gravity": 0.0,
			"damage": 5.8,
			"kb_horiz": 15.5,
			"kb_vert": 4.2,
			"hitstun": 0.75,
			"hit_radius": 0.95,
			"is_strong_mp": true,
			"gains_mp": false,
			"color": Color(0.6, 0.35, 0.15),
			"lifetime": 1.6,
		})
	else:
		var land_pos := global_position + facing_dir * 7.0
		if is_instance_valid(target_node):
			land_pos = target_node.global_position + Vector3(0.0, 0.25, 0.0)
		var g := 22.0
		var horiz_dist := Vector2(land_pos.x - spawn_pos.x, land_pos.z - spawn_pos.z).length()
		var flight_t := clampf(horiz_dist / (13.5 * PROJ_SPEED_SCALE), 0.20, 0.95)
		var v_xz := Vector3(land_pos.x - spawn_pos.x, 0.0, land_pos.z - spawn_pos.z) / flight_t
		var v_y := (land_pos.y - spawn_pos.y + 0.5 * g * flight_t * flight_t) / flight_t
		proj.setup({
			"kind": CombatProjectile.ProjKind.BOMB_THROWN,
			"owner": self,
			"velocity": Vector3(v_xz.x, v_y, v_xz.z),
			"gravity": g,
			"damage": 6.4,
			"kb_horiz": 17.5,
			"kb_vert": 6.2,
			"hitstun": 0.85,
			"hit_radius": 0.75,
			"explode_radius": 3.8,
			"is_strong_mp": true,
			"gains_mp": false,
			"color": Color(1.0, 0.4, 0.1),
			"lifetime": 2.2,
		})

func is_invincible() -> bool:
	return invincible_timer > 0.0 or wakeup_invincible_timer > 0.0

func _begin_wakeup() -> void:
	hit_reaction_kind = ""
	_clear_hit_state()
	_is_guard_crushed = false
	_down_otg_used = false
	_down_hit_recovery = false
	_reset_victim_combo_state()
	wakeup_invincible_timer = maxf(WAKEUP_INVINCIBLE_DURATION, 0.75)
	_set_invincible_visual(true)
	var roll_vec := _get_desired_move_vector()
	if roll_vec.length_squared() > 0.01:
		state = State.WAKEUP_ROLL
		_wakeup_roll_dir = roll_vec.normalized()
		facing_dir = _wakeup_roll_dir
		_wakeup_roll_timer = WAKEUP_ROLL_DURATION
		_dash_dust_timer = 0.0
		VfxHelper.spawn_foot_dust(vfx_parent, global_position + Vector3(0.0, 0.14, 0.0), Color(0.75, 0.90, 1.0))
	else:
		state = State.IDLE
		_reset_rig_neutral_pose()
		VfxHelper.spawn_dust(vfx_parent, global_position, 2)

func _trigger_guard_crush(kb_dir: Vector3, kb_horiz: float, attacker: FighterBase = null) -> void:
	guard_hp = 0.0
	_is_guard_crushed = true
	guard_shield.visible = false
	state = State.STUNNED
	_hitstun_timer = GUARD_CRUSH_STUN
	_active_move = {}
	_special_mode = ""
	_chase_window_timer = 0.0
	_chase_target = null
	_guard_counter_timer = 0.0
	_release_grabbed_stun()
	_apply_rig_hit_reaction("knockback", kb_dir if kb_dir.length_squared() > 0.001 else -facing_dir, 1.35)
	if sd_rig:
		sd_rig.trigger_hit_flash(0.055)
	knockback_vel = kb_dir * kb_horiz
	if is_instance_valid(attacker):
		var to_atk := attacker.global_position - global_position
		to_atk.y = 0.0
		if to_atk.length_squared() > 0.001:
			facing_dir = to_atk.normalized()
	_update_guard_shield_visual()
	VfxHelper.spawn_burst(vfx_parent, global_position + Vector3(0.0, 1.0, 0.0), Color(1.0, 0.25, 0.15), 0.65, 3.6, 0.35)
	VfxHelper.spawn_burst(vfx_parent, global_position + Vector3(0.0, 1.0, 0.0), Color(0.5, 0.9, 1.0), 0.45, 2.8, 0.24)
	VfxHelper.spawn_haki_lightning(vfx_parent, global_position + Vector3(0.0, 1.0, 0.0), 3.8, 8, 0.42)
	VfxHelper.spawn_floating_text(vfx_parent, global_position + Vector3(0.0, 2.3, 0.0), "GUARD CRUSH!", Color(1.0, 0.32, 0.18), 1.45)
	SfxHelper.play(vfx_parent, "guard_break", -4.0)
	if camera_rig:
		camera_rig.add_shake(0.55)
		camera_rig.trigger_impact_frame(2, Color(1.0, 0.28, 0.14), 0.24)
	guard_crushed.emit(self)
	stats_changed.emit()

static var _cached_guard_crest_mesh: ArrayMesh = null
static var _cached_guard_ink_mat: StandardMaterial3D = null

static func _get_anime_guard_ink_mat() -> StandardMaterial3D:
	if _cached_guard_ink_mat == null:
		var imat := StandardMaterial3D.new()
		imat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		imat.albedo_color = Color(0.04, 0.07, 0.14, 0.94)
		imat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		imat.cull_mode = BaseMaterial3D.CULL_DISABLED
		_cached_guard_ink_mat = imat
	return _cached_guard_ink_mat

static func _get_anime_guard_crest_mesh() -> ArrayMesh:
	if _cached_guard_crest_mesh != null:
		return _cached_guard_crest_mesh
	var am := ArrayMesh.new()
	# Surface 0: Flat 6-sided Anime Hexagonal Front Barrier Crest (outer bright cel rim + subtle inner energy pane + twin diagonal facets; ZERO SphereMesh!)
	var st_fill := SurfaceTool.new()
	st_fill.begin(Mesh.PRIMITIVE_TRIANGLES)
	var r_inner := 0.42
	var r_outer := 0.50
	var z_pane := 0.0
	var z_rim := 0.004
	var col_pane := Color(1.0, 1.0, 1.0, 0.20)
	var col_rim := Color(1.0, 1.0, 1.0, 0.94)
	var col_glint := Color(1.0, 1.0, 1.0, 0.52)
	for i in 6:
		var a0 := float(i) * (TAU / 6.0) + PI / 6.0
		var a1 := float(i + 1) * (TAU / 6.0) + PI / 6.0
		var p_in0 := Vector3(cos(a0) * r_inner, sin(a0) * r_inner, z_pane)
		var p_in1 := Vector3(cos(a1) * r_inner, sin(a1) * r_inner, z_pane)
		var p_out0 := Vector3(cos(a0) * r_outer, sin(a0) * r_outer, z_rim)
		var p_out1 := Vector3(cos(a1) * r_outer, sin(a1) * r_outer, z_rim)
		# Inner hex pane triangle
		st_fill.set_color(col_pane)
		st_fill.add_vertex(Vector3(0.0, 0.0, z_pane))
		st_fill.set_color(col_pane)
		st_fill.add_vertex(p_in0)
		st_fill.set_color(col_pane)
		st_fill.add_vertex(p_in1)
		# Crisp anime cel hex rim quad
		st_fill.set_color(col_rim)
		st_fill.add_vertex(p_in0)
		st_fill.set_color(col_rim)
		st_fill.add_vertex(p_out0)
		st_fill.set_color(col_rim)
		st_fill.add_vertex(p_out1)
		st_fill.set_color(col_rim)
		st_fill.add_vertex(p_in0)
		st_fill.set_color(col_rim)
		st_fill.add_vertex(p_out1)
		st_fill.set_color(col_rim)
		st_fill.add_vertex(p_in1)
	# Crisp diagonal anime specular slash across hex face
	var g0 := Vector3(-0.22, -0.26, 0.006)
	var g1 := Vector3(-0.15, -0.26, 0.006)
	var g2 := Vector3(0.22, 0.26, 0.006)
	var g3 := Vector3(0.15, 0.26, 0.006)
	st_fill.set_color(col_glint)
	st_fill.add_vertex(g0)
	st_fill.set_color(col_glint)
	st_fill.add_vertex(g1)
	st_fill.set_color(col_glint)
	st_fill.add_vertex(g2)
	st_fill.set_color(col_glint)
	st_fill.add_vertex(g0)
	st_fill.set_color(col_glint)
	st_fill.add_vertex(g2)
	st_fill.set_color(col_glint)
	st_fill.add_vertex(g3)
	st_fill.commit(am)

	# Surface 1: Hand-drawn dark anime ink contour around outer & inner hex edges
	var st_ink := SurfaceTool.new()
	st_ink.begin(Mesh.PRIMITIVE_TRIANGLES)
	var r_ink_out0 := 0.50
	var r_ink_out1 := 0.532
	var r_ink_in0 := 0.398
	var r_ink_in1 := 0.42
	for i in 6:
		var a0 := float(i) * (TAU / 6.0) + PI / 6.0
		var a1 := float(i + 1) * (TAU / 6.0) + PI / 6.0
		var c0 := cos(a0)
		var s0 := sin(a0)
		var c1 := cos(a1)
		var s1 := sin(a1)
		st_ink.add_vertex(Vector3(c0 * r_ink_out0, s0 * r_ink_out0, 0.005))
		st_ink.add_vertex(Vector3(c0 * r_ink_out1, s0 * r_ink_out1, 0.005))
		st_ink.add_vertex(Vector3(c1 * r_ink_out1, s1 * r_ink_out1, 0.005))
		st_ink.add_vertex(Vector3(c0 * r_ink_out0, s0 * r_ink_out0, 0.005))
		st_ink.add_vertex(Vector3(c1 * r_ink_out1, s1 * r_ink_out1, 0.005))
		st_ink.add_vertex(Vector3(c1 * r_ink_out0, s1 * r_ink_out0, 0.005))

		st_ink.add_vertex(Vector3(c0 * r_ink_in0, s0 * r_ink_in0, 0.005))
		st_ink.add_vertex(Vector3(c0 * r_ink_in1, s0 * r_ink_in1, 0.005))
		st_ink.add_vertex(Vector3(c1 * r_ink_in1, s1 * r_ink_in1, 0.005))
		st_ink.add_vertex(Vector3(c0 * r_ink_in0, s0 * r_ink_in0, 0.005))
		st_ink.add_vertex(Vector3(c1 * r_ink_in1, s1 * r_ink_in1, 0.005))
		st_ink.add_vertex(Vector3(c1 * r_ink_in0, s1 * r_ink_in0, 0.005))
	st_ink.commit(am)
	_cached_guard_crest_mesh = am
	return am

func _suppress_c_grade_wakeup_capsule() -> void:
	if VfxQualityFlags.is_enabled("ENABLE_WAKEUP_CAPSULE_SHELL", ENABLE_WAKEUP_CAPSULE_SHELL):
		return
	if sd_rig == null:
		return
	var gr := sd_rig.get_hero_gimmick_rig() if sd_rig.has_method("get_hero_gimmick_rig") else sd_rig._hero_gimmick_rig
	if gr != null and gr._wakeup_shell != null:
		var old_shell := gr._wakeup_shell
		gr._wakeup_shell = null
		old_shell.visible = false
		var sp := old_shell.get_parent()
		if sp != null:
			sp.remove_child(old_shell)
		old_shell.free()

func _reset_rig_neutral_pose() -> void:
	hit_reaction_kind = ""
	if sd_rig == null:
		return
	_suppress_c_grade_wakeup_capsule()
	sd_rig.set_hit_reaction("", Vector3(0.0, 0.0, -1.0), 1.0)
	sd_rig._last_synced_fighter_hit_kind = ""
	sd_rig._applied_fit_z = 0.0
	sd_rig._applied_kneel_dy = 0.0
	sd_rig._fit_hold_z = 0.0
	if sd_rig.body_pivot != null:
		sd_rig.body_pivot.position = Vector3.ZERO
		sd_rig.body_pivot.scale = Vector3.ONE
	if sd_rig._choreographer != null and sd_rig._choreographer.has_method("reset_pose"):
		sd_rig._choreographer.reset_pose()
	_rig_update_pose(0.20, int(State.IDLE), true, 0.0, "", "", 0.0, get_weapon_archetype(), 0.0)

func _update_guard_shield_visual() -> void:
	if guard_shield != null:
		var crest_on := VfxQualityFlags.is_enabled("ENABLE_ANIME_GUARD_CREST", true) and not VfxQualityFlags.is_enabled("ENABLE_BUBBLE_GUARD_SHIELD", false)
		guard_shield.scale = Vector3.ONE if crest_on else Vector3.ZERO
	if guard_shield_material == null:
		return
	var ratio := clampf(guard_hp / maxf(max_guard_hp, 1.0), 0.0, 1.0)
	var col: Color
	if ratio >= 0.70:
		col = Color(0.26, 0.90, 1.0, 0.90)
	elif ratio >= 0.30:
		col = Color(1.0, 0.86, 0.18, 0.92)
	else:
		col = Color(1.0, 0.24, 0.20, 0.95)
	guard_shield_material.albedo_color = col

func _update_visual_facing() -> void:
	if visual_root:
		if active_emote_id != "":
			if active_emote_is_victory:
				visual_root.rotation.y = 0.0
			elif facing_dir.length_squared() > 0.001:
				visual_root.rotation.y = atan2(facing_dir.x * 0.32, 0.95)
			return
		if facing_dir.length_squared() > 0.001:
			visual_root.rotation.y = atan2(facing_dir.x, facing_dir.z)

func _set_invincible_visual(active: bool) -> void:
	_suppress_c_grade_wakeup_capsule()
	if not active and not _was_invincible_vis:
		return
	_was_invincible_vis = active
	if visual_root:
		visual_root.visible = true
	# #10 Cool-silver invulnerability rim across BOTH legacy (_toon_mats) AND Modular v2 (_modular_toon_mats)
	var ctrl := _ensure_hit_state_vfx_binding()
	if ctrl != null:
		var dur := maxf(wakeup_invincible_timer, maxf(invincible_timer, 0.75))
		ctrl.call("set_wakeup_invuln_rim", sd_rig, active, self, dur)

func _handle_body_morph_active_frames(windup: float, active: float, active_progress: float) -> void:
	var dmg: float = float(_active_move.get("damage", 5.0))
	var kbh: float = float(_active_move.get("kb_horiz", 8.0))
	var kbv: float = float(_active_move.get("kb_vert", 4.0))
	var stun: float = float(_active_move.get("hitstun", 0.90))
	var rad: float = float(_active_move.get("radius", 2.40))
	var col: Color = _active_move.get("fx_color", Color(0.28, 0.90, 1.0)) as Color
	var breaks_g: bool = bool(_active_move.get("breaks_guard", false))
	var causes_kd: bool = bool(_active_move.get("causes_knockdown", false))
	var opens_ch: bool = bool(_active_move.get("opens_chase", false))
	var c_bounce: bool = bool(_active_move.get("causes_bounce", false))
	var b_vy: float = float(_active_move.get("bounce_vy", 8.0))

	# Phase 5 + #10 Phase 2: Fire archetype special VFX strictly at impact_progress (NEVER early while raising fists!)
	var hook_req_prog := float(_active_move.get("impact_progress", 0.0))
	if _multi_hit_stage == 0 and not _attack_hit_done and (hook_req_prog <= 0.0 or active_progress >= hook_req_prog):
		var sp_vfx_ctrl := _get_hit_state_vfx_controller()
		if sp_vfx_ctrl and sp_vfx_ctrl.has_method("spawn_archetype_special_vfx"):
			var hook_col := Color(0.88, 0.72, 0.44) if _special_mode == "morph_agile_sand_kick" else (Color(0.24, 0.90, 1.0) if _special_mode == "morph_agile_zxc" else col)
			var hook_pos := _get_exact_limb_floor_pos("right_hand") if _special_mode in ["morph_heavy_zx_pound", "morph_heavy_zxc"] else global_position
			sp_vfx_ctrl.call("spawn_archetype_special_vfx", _special_mode, hook_pos, facing_dir, hook_col)

	# 1) Slimmed Agile & Balanced Multi-Hit Specials (1~3 crisp hits — zero divide-by-zero on hits==1!)
	if _special_mode in ["morph_agile_kick", "morph_agile_upper", "morph_agile_slam", "morph_agile_zxc", "morph_bal_slam", "morph_bal_zxc"]:
		var total_hits: int = maxi(1, int(_active_move.get("hits", 1)))
		while _multi_hit_stage < total_hits and active_progress >= float(_multi_hit_stage) / float(total_hits):
			var is_fin := (_multi_hit_stage == total_hits - 1)
			_multi_hit_stage += 1
			if is_fin:
				_attack_hit_done = true
			var emit_p := _get_attack_emit_transform(str(_active_move.get("emit_socket", "right_hand"))).origin
			var sub_dmg := dmg if total_hits <= 1 else (dmg * (0.42 if is_fin else (0.58 / float(total_hits - 1))))
			if _special_mode == "morph_agile_kick":
				if is_fin:
					VfxHelper.spawn_floating_text(vfx_parent, global_position + Vector3(0.0, 2.30, 0.0), "공중 2연 킥!", col, 0.88)
				_perform_melee_check(rad, sub_dmg, kbh if is_fin else 0.28, kbv if is_fin else 3.8, stun if is_fin else 0.62, false, opens_ch, col, false, false, 0.0, is_fin and c_bounce, b_vy)
			elif _special_mode == "morph_agile_upper":
				if is_fin:
					VfxHelper.spawn_floating_text(vfx_parent, global_position + Vector3(0.0, 2.35, 0.0), "섬광 어퍼!", col, 0.92)
				_perform_melee_check(rad, sub_dmg, kbh if is_fin else 0.28, kbv if is_fin else 4.2, stun if is_fin else 0.68, false, true, col, false, false)
			elif _special_mode in ["morph_agile_slam", "morph_agile_zxc"]:
				# #10 Phase 2: Bone-tracked cyan BladeTrail3D + exact contact starbursts own Agile ZXC!
				var zxc_col := Color(0.24, 0.90, 1.0)
				if is_fin:
					if is_on_floor():
						VfxHelper.spawn_shockwave_ring_exact(vfx_parent, Vector3(global_position.x, global_position.y + 0.06, global_position.z), zxc_col, 1.85, 0.24)
					VfxHelper.spawn_floating_text(vfx_parent, global_position + Vector3(0.0, 2.40, 0.0), "질풍 3연섬 피니시!!", zxc_col, 1.02)
					if camera_rig:
						camera_rig.add_shake(0.58)
						camera_rig.add_fov_punch(4.6)
				var ag_hit := _perform_melee_check(rad, sub_dmg, kbh if is_fin else 0.32, kbv if is_fin else 2.2, stun if is_fin else 0.62, false, false, zxc_col, is_fin and breaks_g, is_fin and causes_kd, 0.0, false, b_vy)
				if is_fin and ag_hit and _special_mode == "morph_agile_zxc" and camera_rig:
					camera_rig.trigger_slowmo(0.32, 0.08)
					camera_rig.trigger_impact_frame(1, zxc_col, 0.075)
			else:
				# morph_bal_slam / morph_bal_zxc: 2-hit Crimson Heavy Finisher (bone trails + contact starbursts!)
				if is_fin:
					if is_on_floor():
						VfxHelper.spawn_shockwave_ring_exact(vfx_parent, Vector3(global_position.x, global_position.y + 0.06, global_position.z), col, 2.05, 0.26)
					VfxHelper.spawn_floating_text(vfx_parent, global_position + Vector3(0.0, 2.40, 0.0), "크림슨 2연격 피니시!!", Color(1.0, 0.72, 0.22), 1.02)
					if camera_rig:
						camera_rig.add_shake(0.70)
						camera_rig.add_fov_punch(5.2)
				var bal_hit := _perform_melee_check(rad, sub_dmg, kbh if is_fin else 0.55, kbv if is_fin else 2.2, stun if is_fin else 0.78, false, false, col, is_fin and breaks_g, is_fin and causes_kd, 0.0, false, b_vy)
				if is_fin and bal_hit and _special_mode == "morph_bal_zxc" and camera_rig:
					camera_rig.trigger_slowmo(0.32, 0.08)
					camera_rig.trigger_impact_frame(1, col, 0.075)
			SfxHelper.play(vfx_parent, "hit_heavy" if is_fin else "hit_light", -5.0, 0.96 + float(_multi_hit_stage) * 0.06)
		return

	# 2) Aerial Specials (Agile V+XC Uppercut / Screw, Balanced V+XC Bounce Extend, Heavy V+XC Lock-on Slam)
	if _special_mode == "morph_agile_air_fin":
		if not _attack_hit_done and (active_progress >= 0.24 or is_on_floor()):
			_attack_hit_done = true
			_multi_hit_stage = maxi(_multi_hit_stage, 1)
			# #10 Phase 2: Removed detached lightning_haki wave; bone-tracked limb trail + contact impact own the arc!
			VfxHelper.spawn_floating_text(vfx_parent, global_position + Vector3(0.0, 2.35, 0.0), "에어 스크류!!", col, 0.92)
			SfxHelper.play(vfx_parent, "hit_heavy", -4.5, 1.22)
			var landed_sc := _perform_melee_check(rad, dmg, kbh, kbv, stun, false, opens_ch, col, breaks_g, causes_kd, 0.0, false, b_vy)
			if landed_sc and not is_on_floor():
				velocity.y = minf(velocity.y, -9.5)
			_attack_elapsed = windup + active
		return

	if _special_mode == "jw_agile_air_upper":
		if not _attack_hit_done and (active_progress >= 0.22 or is_on_floor()):
			_attack_hit_done = true
			_multi_hit_stage = maxi(_multi_hit_stage, 1)
			# #10 Phase 2: Removed giant detached purple lightning_haki wave & midair vertical vortex!
			# Real Skeleton3D arm ribbon trail + exact 3D contact starburst own Agile VXC Air Uppercut!
			VfxHelper.spawn_floating_text(vfx_parent, global_position + Vector3(0.0, 2.35, 0.0), "공중 어퍼컷! →[V]!", col, 0.92)
			SfxHelper.play(vfx_parent, "hit_heavy", -4.2, 1.30)
			var up_hit := _perform_melee_check(rad, dmg, kbh, kbv, stun, false, true, col, false, false, 0.0, false, b_vy)
			if up_hit and not is_on_floor():
				var near_up_h := _find_nearest_enemy(2.8)
				if is_instance_valid(near_up_h) and global_position.y > near_up_h.global_position.y + 0.25:
					velocity.y = clampf(velocity.y, -0.5, 2.2)
				else:
					velocity.y = clampf(velocity.y, 2.2, 3.6)
			_attack_elapsed = windup + active
		return

	if _special_mode in ["morph_bal_air_fin", "morph_bal_vxc_extend", "morph_heavy_air_fin", "morph_heavy_vxc_slam"]:
		var is_heavy_vxc := (_special_mode in ["morph_heavy_air_fin", "morph_heavy_vxc_slam"])
		var is_bal_vxc := (_special_mode == "morph_bal_vxc_extend")
		var near_air_t := _find_nearest_enemy(rad * 0.95)
		var contact_ready := is_on_floor() or active_progress >= 0.72 or (is_instance_valid(near_air_t) and global_position.distance_to(near_air_t.global_position) <= rad * 0.95 and active_progress >= 0.14)
		if not _attack_hit_done and contact_ready:
			_attack_hit_done = true
			_multi_hit_stage = maxi(_multi_hit_stage, 1)
			var impact_c := global_position + facing_dir * 0.75
			if is_on_floor():
				if is_heavy_vxc:
					VfxHelper.spawn_ground_slam_impact(vfx_parent, _get_exact_limb_floor_pos(), col, 1.12)
				else:
					VfxHelper.spawn_shockwave_ring_exact(vfx_parent, _get_exact_limb_floor_pos(), col, clampf(rad * 0.50, 0.95, 1.55), 0.26)
			if is_heavy_vxc:
				VfxHelper.spawn_floating_text(vfx_parent, global_position + Vector3(0.0, 2.45, 0.0), "공중 내려찍기!!", col, 1.02)
				if camera_rig:
					camera_rig.add_shake(0.72)
					camera_rig.add_fov_punch(5.0)
			elif is_bal_vxc:
				VfxHelper.spawn_floating_text(vfx_parent, global_position + Vector3(0.0, 2.35, 0.0), "공중 바운드 연장!!", col, 0.94)
			SfxHelper.play(vfx_parent, "ground_bounce", -4.0, 0.85 if is_heavy_vxc else 1.06)
			_perform_aoe_at(impact_c, rad, dmg, kbh, kbv, stun, false, col, breaks_g, causes_kd, 0.0, c_bounce, b_vy, opens_ch)
			_attack_elapsed = windup + active
		return

	if _attack_hit_done:
		return
	var req_impact_prog := float(_active_move.get("impact_progress", 0.0))
	if req_impact_prog > 0.0 and active_progress < req_impact_prog:
		return
	_attack_hit_done = true
	_multi_hit_stage = maxi(_multi_hit_stage, 1)
	var hit_center := global_position + facing_dir * 1.15

	match _special_mode:
		"morph_agile_sand_kick":
			# Agile ZC: Pure warm ochre sand-kick poke (2.85m, light stagger 0.36s, NO legacy gray dust spheres!)
			var sand_col := Color(0.88, 0.72, 0.44)
			VfxHelper.spawn_floating_text(vfx_parent, global_position + Vector3(0.0, 2.25, 0.0), "모래 차기!", sand_col, 0.82)
			SfxHelper.play(vfx_parent, "dash", -7.0, 1.32)
			_perform_melee_check(rad, dmg, kbh, 0.0, stun, false, false, sand_col, false, false, 0.0, false, 0.0)

		"morph_agile_zx_launch":
			# Agile ZX: Controlled camera-band launcher (1.9~2.2m -> [V] Air Chase!) — bone-tracked foot trail owns arc!
			VfxHelper.spawn_floating_text(vfx_parent, global_position + Vector3(0.0, 2.35, 0.0), "회전 올려차기! →[V]", col, 0.90)
			SfxHelper.play(vfx_parent, "hit_heavy", -4.2, 1.26)
			if camera_rig:
				camera_rig.add_shake(0.36)
				camera_rig.add_fov_punch(3.0)
			_perform_melee_check(rad, dmg, kbh, kbv, stun, false, true, col, false, false, 0.0, false, 0.0)

		"aqua_v_launch", "morph_agile_charge_launch":
			SfxHelper.play(vfx_parent, "hit_heavy", -4.0, 1.28)
			if camera_rig:
				camera_rig.add_shake(0.42)
				camera_rig.add_fov_punch(3.6)
			_perform_melee_check(rad, dmg, kbh, kbv, stun, true, true, col, breaks_g, false)

		"morph_agile_rush":
			SfxHelper.play(vfx_parent, "hit_heavy", -4.5, 1.24)
			_perform_melee_check(rad, dmg, kbh, kbv, stun, false, true, col, false, false, 0.0, false, 0.0)

		"morph_bal_duck_hook":
			# Balanced ZC: Short fast ducking approach + hook poke — bone-tracked fist ribbon owns hook arc!
			VfxHelper.spawn_floating_text(vfx_parent, global_position + Vector3(0.0, 2.25, 0.0), "더킹 훅!", col, 0.82)
			SfxHelper.play(vfx_parent, "dash", -7.0, 1.18)
			_perform_melee_check(rad, dmg, kbh, 0.0, stun, false, false, col, false, false, 0.0, false, 0.0)

		"morph_bal_zx_bounce", "morph_bal_dxc_extend":
			# Balanced ZX / DXC: Pure Ground-Bounce + MP Extension — NEVER spawn floor sparks on empty floor!
			# Bone-tracked kick ribbon tracks the downward swing; floor crater fires ONLY at victim's exact floor impact!
			var bal_lbl := "마나 바운드 연장!!" if _special_mode == "morph_bal_dxc_extend" else "확정 바운드 스매시!!"
			VfxHelper.spawn_floating_text(vfx_parent, global_position + Vector3(0.0, 2.35, 0.0), bal_lbl, col, 0.94)
			SfxHelper.play(vfx_parent, "ground_bounce", -4.2, 1.05)
			if camera_rig:
				camera_rig.add_shake(0.46)
				camera_rig.add_fov_punch(3.4)
			if _special_mode == "morph_bal_dxc_extend":
				velocity.x *= 0.15
				velocity.z *= 0.15
				_perform_aoe_at(global_position + facing_dir * 0.65 + Vector3(0.0, 0.95, 0.0), rad, dmg, kbh, kbv, stun, false, col, breaks_g, false, 0.0, true, b_vy, false)
			else:
				_perform_melee_check(rad, dmg, kbh, kbv, stun, false, false, col, breaks_g, false, 0.0, true, b_vy)

		"morph_bal_kick", "morph_bal_rush", "morph_bal_upper", "morph_bal_charge_bounce", "jw_bal_dash_xc_hook", "jw_bal_zx_hook":
			var is_big := (_special_mode in ["morph_bal_upper", "morph_bal_charge_bounce", "jw_bal_dash_xc_hook", "jw_bal_zx_hook"])
			SfxHelper.play(vfx_parent, "guard_break" if breaks_g else "ground_bounce", -4.2, 1.04)
			if camera_rig:
				camera_rig.add_shake(0.52 if is_big else 0.38)
				camera_rig.add_fov_punch(3.8 if is_big else 2.8)
			if _special_mode == "jw_bal_dash_xc_hook":
				velocity.x *= 0.15
				velocity.z *= 0.15
				_perform_aoe_at(global_position + facing_dir * 0.55 + Vector3(0.0, 0.95, 0.0), rad + 0.75, dmg, kbh, kbv, stun, false, col, breaks_g, causes_kd, 0.0, c_bounce, b_vy, false)
			else:
				_perform_melee_check(rad, dmg, kbh, kbv, stun, _special_mode == "morph_bal_charge_bounce", false, col, breaks_g, causes_kd, 0.0, c_bounce, b_vy)

		"morph_heavy_hand_clap":
			# Heavy ZC: Short-range frontal cone hand-clap shockwave anchored right at clapping palms!
			var clap_p := _get_attack_emit_transform("right_hand").origin
			if not clap_p.is_finite() or clap_p.distance_to(global_position) > 2.0:
				clap_p = global_position + facing_dir * 0.55 + Vector3(0.0, 1.12, 0.0)
			VfxHelper.spawn_shockwave_ring_exact(vfx_parent, clap_p, col, 1.25, 0.20, facing_dir)
			VfxHelper.spawn_floating_text(vfx_parent, global_position + Vector3(0.0, 2.35, 0.0), "핸드 클랩!", col, 0.86)
			SfxHelper.play(vfx_parent, "hit_heavy", -5.5, 0.88)
			_perform_melee_check(rad, dmg, kbh, 0.0, stun, false, false, col, false, false, 0.0, false, 0.0)

		"morph_heavy_zx_pound", "morph_heavy_zxc":
			# Heavy ZX (Ground Pound OTG) & Heavy ZXC (Earthshatter Quake Ultimate) — crater strictly under slamming fists!
			var is_hzxc := (_special_mode == "morph_heavy_zxc")
			var slam_c := global_position + facing_dir * (1.25 if is_hzxc else 1.05)
			var fist_floor_p := _get_exact_limb_floor_pos("right_hand")
			VfxHelper.spawn_ground_slam_impact(vfx_parent, fist_floor_p, col, 1.28 if is_hzxc else 1.04)
			VfxHelper.spawn_floating_text(vfx_parent, global_position + Vector3(0.0, 2.50, 0.0), "대지 분쇄 진동파!!" if is_hzxc else "대지 강타! (OTG)", col, 1.15 if is_hzxc else 0.98)
			SfxHelper.play(vfx_parent, "ko" if is_hzxc else "ground_bounce", -3.2, 0.76)
			if camera_rig:
				camera_rig.add_shake(0.74 if is_hzxc else 0.56)
				camera_rig.add_fov_punch(5.0 if is_hzxc else 3.8)
			var prev_landed := _attack_landed_this_move
			_perform_aoe_at(slam_c, rad, dmg, kbh, kbv, stun, false, col, true, true, 0.0, false, 0.0, false)
			var h_landed := _attack_landed_this_move and not prev_landed
			if is_hzxc and h_landed and camera_rig:
				camera_rig.trigger_slowmo(0.28, 0.09)
				camera_rig.trigger_impact_frame(1, col, 0.075)

		"morph_heavy_dxc_lockon":
			# Heavy DXC: Short lock-on bulldozer punch — bone-tracked fist ribbon + contact starburst own the punch!
			VfxHelper.spawn_floating_text(vfx_parent, global_position + Vector3(0.0, 2.45, 0.0), "락온 불도저 펀치!", col, 1.00)
			SfxHelper.play(vfx_parent, "guard_break", -3.4, 0.82)
			if camera_rig:
				camera_rig.add_shake(0.64)
				camera_rig.add_fov_punch(4.4)
			_perform_melee_check(rad, dmg, kbh, kbv, stun, false, false, col, true, true, 0.0, false, 0.0)

		"jw_heavy_cmd_grab":
			# Jungwon Heavy MP Command Grab: bypasses Guard, slams victim onto floor for high bounce -> full-charge homerun!
			var grab_t := _find_nearest_enemy(rad + 0.35)
			if is_instance_valid(grab_t) and not grab_t.is_invincible() and not (grab_t.state in [State.DOWNED, State.DEAD]):
				var to_gt := grab_t.global_position - global_position
				to_gt.y = 0.0
				if to_gt.length_squared() < 0.001 or facing_dir.dot(to_gt.normalized()) >= -0.15:
					var slam_spot := _find_safe_blink_pos(global_position, global_position + facing_dir * 1.15)
					slam_spot.y = global_position.y
					grab_t.global_position = slam_spot
					grab_t.guard_shield.visible = false
					if grab_t.state == State.GUARD:
						grab_t.state = State.IDLE
					VfxHelper.spawn_ground_slam_impact(vfx_parent, Vector3(slam_spot.x, slam_spot.y + 0.04, slam_spot.z), col, 1.08)
					VfxHelper.spawn_floating_text(vfx_parent, global_position + Vector3(0.0, 2.50, 0.0), "가드무시 패대기!! →[X홀드]!", Color(1.0, 0.80, 0.18), 1.08)
					SfxHelper.play(vfx_parent, "grab", -3.5, 0.85)
					if camera_rig:
						camera_rig.add_shake(0.62)
						camera_rig.add_fov_punch(4.4)
					var g_landed := grab_t.receive_hit(self, dmg, facing_dir, kbh, kbv, stun, col, true, false, true, true, b_vy, false)
					if g_landed:
						_jw_cmd_grab_bounced_timer = 1.65
						_combo_step = 0
						_combo_reset_timer = 0.0
						on_attack_landed(false, grab_t, true, false, false, false, false)
						_attack_elapsed = windup + active

		"jw_heavy_charge_homerun":
			var hr_c := global_position + facing_dir * 1.15
			VfxHelper.spawn_floating_text(vfx_parent, global_position + Vector3(0.0, 2.55, 0.0), "홈런 스윙!!" if kbh >= 25.0 else "풀차지 넉백!", Color(1.0, 0.82, 0.18), 1.15)
			SfxHelper.play(vfx_parent, "ko" if kbh >= 25.0 else "guard_break", -3.0, 0.82)
			if camera_rig:
				camera_rig.add_shake(0.72 if kbh >= 25.0 else 0.56)
				camera_rig.add_fov_punch(5.2 if kbh >= 25.0 else 4.0)
			for node in get_tree().get_nodes_in_group("fighters"):
				if node == self or not is_instance_valid(node) or is_allied_with(node):
					continue
				var tf := node as FighterBase
				if tf == null or tf.is_dead_or_respawning:
					continue
				var flat_d := Vector2(tf.global_position.x - hr_c.x, tf.global_position.z - hr_c.z).length()
				if flat_d <= rad * 0.90 and _can_hit_target_vertically(global_position, tf, true, kbv, false):
					var was_g := (tf.state == State.GUARD)
					if tf.receive_hit(self, dmg, facing_dir, kbh, kbv, stun, col, true, true, false, false, b_vy, false):
						on_attack_landed(true, tf, false, true, false, was_g and not tf._is_guard_crushed, false)

		"morph_heavy_kick", "morph_heavy_upper", "morph_heavy_slam", "morph_heavy_charge_slam":
			# Heavy Body Ground-Slam: strictly under slamming limb on floor!
			var is_ult_h := (_special_mode in ["morph_heavy_slam", "morph_heavy_charge_slam"])
			var slam_c := global_position + facing_dir * (1.35 if is_ult_h else 1.15)
			VfxHelper.spawn_ground_slam_impact(vfx_parent, _get_exact_limb_floor_pos(), col, 1.18 if is_ult_h else 0.98)
			if _special_mode == "morph_heavy_slam":
				VfxHelper.spawn_floating_text(vfx_parent, global_position + Vector3(0.0, 2.55, 0.0), "대지 분쇄 땅찍!!", Color(1.0, 0.78, 0.16), 1.25)
			elif _special_mode != "morph_heavy_charge_slam":
				var pop_h := "타이탄 땅찍!!" if _special_mode == "morph_heavy_upper" else "대지 스톰프!!"
				VfxHelper.spawn_floating_text(vfx_parent, global_position + Vector3(0.0, 2.45, 0.0), pop_h, col, 1.02)
			SfxHelper.play(vfx_parent, "ko" if is_ult_h else "guard_break", -3.0, 0.74)
			if camera_rig:
				camera_rig.add_shake(0.74 if is_ult_h else 0.58)
				camera_rig.add_fov_punch(5.2 if is_ult_h else 4.2)
			_perform_aoe_at(slam_c, rad, dmg, kbh, kbv, stun, _special_mode == "morph_heavy_charge_slam", col, true, true, 0.0, c_bounce, b_vy, false)

		"morph_heavy_rush":
			# Heavy Body: Savage Bulldozer Charge (bone-tracked heavy trail + contact starbursts!)
			VfxHelper.spawn_floating_text(vfx_parent, global_position + Vector3(0.0, 2.45, 0.0), "세비지 불도저!!", col, 1.02)
			SfxHelper.play(vfx_parent, "guard_break", -3.2, 0.80)
			if camera_rig:
				camera_rig.add_shake(0.76)
				camera_rig.add_fov_punch(5.5)
			_perform_melee_check(rad, dmg, kbh, kbv, stun, false, false, col, true, true)

func _handle_mypage_skill_active_frames(_windup: float, _active: float, active_progress: float) -> void:
	var dmg: float = float(_active_move.get("damage", 6.0))
	var kbh: float = float(_active_move.get("kb_horiz", 8.0))
	var kbv: float = float(_active_move.get("kb_vert", 3.0))
	var stun: float = float(_active_move.get("hitstun", 0.65))
	var rad: float = float(_active_move.get("radius", 3.2))
	var col: Color = _active_move.get("fx_color", Color(1.0, 0.74, 0.18)) as Color
	var lbl: String = str(_active_move.get("label", "필살기!!"))
	var breaks_g: bool = bool(_active_move.get("breaks_guard", false))
	var causes_kd: bool = bool(_active_move.get("causes_knockdown", false))
	var opens_ch: bool = bool(_active_move.get("opens_chase", false))
	var c_bounce: bool = bool(_active_move.get("causes_bounce", false))
	var b_vy: float = float(_active_move.get("bounce_vy", 8.4))

	if _special_mode in ["mypage_zx_chase_rush", "mypage_zxc_tempest_burst"]:
		var total_hits: int = maxi(1, int(_active_move.get("hits", 2)))
		var is_ult_mp := (_special_mode == "mypage_zxc_tempest_burst")
		while _multi_hit_stage < total_hits and active_progress >= float(_multi_hit_stage) / float(total_hits):
			var is_fin := (_multi_hit_stage == total_hits - 1)
			_multi_hit_stage += 1
			if is_fin:
				_attack_hit_done = true
			var sub_dmg := dmg * (0.44 if is_fin else (0.56 / float(maxi(1, total_hits - 1))))
			var hit_p := global_position + facing_dir * 0.95 + Vector3(0.0, 0.90, 0.0)
			VfxHelper.spawn_burst(vfx_parent, hit_p, col, 0.42 if is_fin else 0.24, 2.4 if is_fin else 1.4, 0.22)
			if is_fin:
				VfxHelper.spawn_shockwave_ring_exact(vfx_parent, global_position + Vector3(0.0, 0.18, 0.0) + facing_dir * 1.0, col, rad * 0.85, 0.26)
				VfxHelper.spawn_floating_text(vfx_parent, global_position + Vector3(0.0, 2.45, 0.0), lbl, col, 1.08 if is_ult_mp else 0.92)
			SfxHelper.play(vfx_parent, "hit_heavy" if is_fin else "hit_light", -4.2, 0.96 + float(_multi_hit_stage) * 0.08)
			var landed_m := false
			if is_ult_mp:
				var prev_ul := _attack_landed_this_move
				_perform_aoe_at(global_position + facing_dir * 0.85, rad, sub_dmg, kbh if is_fin else 1.2, kbv if is_fin else 2.2, stun if is_fin else 0.62, false, col, is_fin and breaks_g, is_fin and causes_kd, 0.0, false, 0.0, is_fin and opens_ch)
				landed_m = _attack_landed_this_move or prev_ul
			else:
				landed_m = _perform_melee_check(rad, sub_dmg, kbh if is_fin else 0.6, kbv if is_fin else 2.4, stun if is_fin else 0.56, false, is_fin and opens_ch, col, false, false, 0.0, false, 0.0)
			if is_ult_mp and is_fin and landed_m and camera_rig:
				camera_rig.add_shake(0.68)
				camera_rig.add_fov_punch(5.0)
				camera_rig.trigger_slowmo(0.30, 0.08)
				camera_rig.trigger_impact_frame(1, col, 0.075)
		return

	if _attack_hit_done:
		return
	_attack_hit_done = true
	_multi_hit_stage = maxi(_multi_hit_stage, 1)
	var center := global_position + facing_dir * 1.15
	match _special_mode:
		"mypage_zc_shock_pulse":
			VfxHelper.spawn_shockwave_ring_exact(vfx_parent, center + Vector3(0.0, 0.95, 0.0), col, 1.85, 0.22)
			VfxHelper.spawn_floating_text(vfx_parent, global_position + Vector3(0.0, 2.30, 0.0), lbl, col, 0.88)
			SfxHelper.play(vfx_parent, "hit_heavy", -5.0, 1.15)
			_perform_melee_check(rad, dmg, kbh, kbv, stun, false, false, col, false, false)
		"mypage_zc_gravity_field":
			VfxHelper.spawn_shockwave_ring_exact(vfx_parent, center + Vector3(0.0, 0.16, 0.0), col, rad * 0.82, 0.30)
			VfxHelper.spawn_floating_text(vfx_parent, global_position + Vector3(0.0, 2.30, 0.0), lbl, col, 0.88)
			SfxHelper.play(vfx_parent, "guard_break", -5.5, 0.88)
			_perform_aoe_at(center, rad, dmg, kbh, kbv, stun, false, col, false, false)
		"mypage_zc_counter_step":
			VfxHelper.spawn_burst(vfx_parent, center + Vector3(0.0, 0.90, 0.0), col, 0.34, 1.8, 0.20)
			VfxHelper.spawn_floating_text(vfx_parent, global_position + Vector3(0.0, 2.30, 0.0), lbl, col, 0.88)
			SfxHelper.play(vfx_parent, "hit_heavy", -5.0, 1.22)
			_perform_melee_check(rad, dmg, kbh, kbv, stun, false, false, col, false, false)
		"mypage_zx_rising_drive":
			VfxHelper.spawn_rising_launch_vortex(vfx_parent, center, col, 1.05)
			VfxHelper.spawn_floating_text(vfx_parent, global_position + Vector3(0.0, 2.38, 0.0), lbl, col, 0.94)
			SfxHelper.play(vfx_parent, "hit_heavy", -4.2, 1.26)
			_perform_melee_check(rad, dmg, kbh, kbv, stun, false, opens_ch, col, false, false)
		"mypage_zx_bound_crush":
			VfxHelper.spawn_ground_slam_impact(vfx_parent, center, facing_dir, col, rad * 0.38, false)
			VfxHelper.spawn_floating_text(vfx_parent, global_position + Vector3(0.0, 2.38, 0.0), lbl, col, 0.96)
			SfxHelper.play(vfx_parent, "ground_bounce", -4.0, 1.02)
			_perform_melee_check(rad, dmg, kbh, kbv, stun, false, false, col, false, false, 0.0, c_bounce, b_vy)
		"mypage_zxc_quake_homerun":
			VfxHelper.spawn_ground_slam_impact(vfx_parent, center, facing_dir, col, rad * 0.48, false)
			VfxHelper.spawn_shockwave_ring_exact(vfx_parent, center + Vector3(0.0, 0.18, 0.0), col, rad * 0.95, 0.30)
			VfxHelper.spawn_floating_text(vfx_parent, global_position + Vector3(0.0, 2.52, 0.0), lbl, col, 1.16)
			SfxHelper.play(vfx_parent, "ko", -3.0, 0.78)
			if camera_rig:
				camera_rig.add_shake(0.76)
				camera_rig.add_fov_punch(5.4)
			var prev_qh := _attack_landed_this_move
			_perform_aoe_at(center, rad, dmg, kbh, kbv, stun, false, col, true, true, 0.0, false, 0.0, false)
			var q_hit := _attack_landed_this_move and not prev_qh
			if q_hit and camera_rig:
				camera_rig.trigger_slowmo(0.28, 0.09)
				camera_rig.trigger_impact_frame(1, col, 0.075)
		"mypage_zxc_aegis_breaker":
			VfxHelper.spawn_burst(vfx_parent, center + Vector3(0.0, 0.95, 0.0), col, 0.56, 3.1, 0.26)
			VfxHelper.spawn_ground_slam_impact(vfx_parent, center, facing_dir, col, rad * 0.42, false)
			VfxHelper.spawn_floating_text(vfx_parent, global_position + Vector3(0.0, 2.52, 0.0), lbl, col, 1.16)
			SfxHelper.play(vfx_parent, "guard_break", -3.0, 0.84)
			if camera_rig:
				camera_rig.add_shake(0.74)
				camera_rig.add_fov_punch(5.2)
			var prev_ah := _attack_landed_this_move
			_perform_aoe_at(center, rad, dmg, kbh, kbv, stun, false, col, true, true, 0.0, false, 0.0, false)
			var a_hit := _attack_landed_this_move and not prev_ah
			if a_hit and camera_rig:
				camera_rig.trigger_slowmo(0.28, 0.09)
				camera_rig.trigger_impact_frame(1, col, 0.075)
func _trigger_awakened_cam_impact(col: Color, is_ult: bool, shake_amp: float = 0.72, fov_amp: float = 5.4) -> void:
	if camera_rig == null:
		return
	camera_rig.add_shake(shake_amp)
	camera_rig.add_fov_punch(fov_amp)
	if is_ult:
		camera_rig.trigger_impact_frame(2, col, 0.26)

func _execute_awakened_active_frames(windup: float, active: float, active_progress: float) -> bool:
	if not _special_mode.begins_with("awk_"):
		return false

	var dmg: float = float(_active_move.get("damage", 10.0))
	var kbh: float = float(_active_move.get("kb_horiz", 17.5))
	var kbv: float = float(_active_move.get("kb_vert", 5.8))
	var stun: float = float(_active_move.get("hitstun", 0.88))
	var rad: float = float(_active_move.get("radius", 3.6))
	var col: Color = _active_move.get("fx_color", Color(1.0, 0.84, 0.24)) as Color
	var slot: String = str(_active_move.get("awakened_slot", _active_move.get("slot", "")))
	var breaks_g: bool = bool(_active_move.get("breaks_guard", slot == "a_x" or slot == "a_b"))
	var causes_kd: bool = bool(_active_move.get("causes_knockdown", slot != "a_s"))
	var opens_ch: bool = bool(_active_move.get("opens_chase", false))
	var c_bounce: bool = bool(_active_move.get("causes_bounce", false))
	var b_vy: float = float(_active_move.get("bounce_vy", 8.4))
	var elem_id: String = _resolve_move_vfx_element(_active_move, _special_mode)
	var is_ult: bool = (slot == "a_x")

	# 1) Multi-stage / multi-projectile / spin modes
	if _special_mode == "awk_cyber_plasma3":
		while _multi_hit_stage < 3 and active_progress >= float(_multi_hit_stage) / 3.0:
			var idx := _multi_hit_stage
			_multi_hit_stage += 1
			var is_fin := (idx == 2)
			var degs := [-8.0, 0.0, 8.0]
			var pdir := facing_dir.rotated(Vector3.UP, deg_to_rad(degs[idx]))
			var sub_dmg := dmg * (0.40 if is_fin else 0.30)
			_spawn_custom_projectile(CombatProjectile.ProjKind.CYBER_WAVE, pdir, 32.0, 1.35, sub_dmg, kbh if is_fin else 6.5, kbv if is_fin else 2.0, stun if is_fin else 0.45, is_fin, 6.0, is_fin, 0.0, 0.0, "cyber_plasma_slash")
			var cx := global_position + Vector3(0.0, 1.0, 0.0) + pdir * 1.4
			VfxHelper.spawn_slash_arc_exact(vfx_parent, cx, pdir, col, 2.5, 0.22, -18.0 + float(idx) * 18.0, "shadow_cyber")
			if is_fin:
				VfxHelper.spawn_haki_lightning(vfx_parent, cx, 2.6, 6, 0.30)
			SfxHelper.play(vfx_parent, "hit_heavy" if is_fin else "dash", -5.5, 1.25 + float(idx) * 0.12)
		_attack_hit_done = (_multi_hit_stage >= 3)
		return true

	if _special_mode == "awk_yasuo_gale_twin":
		while _multi_hit_stage < 2 and active_progress >= float(_multi_hit_stage) * 0.46:
			var is_fin := (_multi_hit_stage == 1)
			_multi_hit_stage += 1
			var yaw := atan2(facing_dir.x, facing_dir.z)
			VfxHelper.spawn_afterimage(vfx_parent, global_position + Vector3(0.0, 0.85, 0.0), 0.38, 1.65, col, yaw, 0.48)
			var g_off := rad * 0.55
			var g_eff := rad * 0.72 + 0.5
			var cx := global_position + Vector3(0.0, 1.0, 0.0) + facing_dir * g_off
			VfxHelper.spawn_slash_arc_exact(vfx_parent, cx, facing_dir, col, g_eff, 0.26, -26.0 if is_fin else 26.0, "flame")
			VfxHelper.spawn_flame_pillar(vfx_parent, cx * Vector3(1.0, 0.0, 1.0), 4.0, g_eff * 0.72, col, 0.30)
			if is_fin:
				VfxHelper.spawn_shockwave_ring_exact(vfx_parent, cx * Vector3(1.0, 0.0, 1.0) + Vector3(0.0, 0.16, 0.0), col, g_eff, 0.28)
				_trigger_awakened_cam_impact(col, false, 0.65, 4.8)
			SfxHelper.play(vfx_parent, "hit_heavy" if is_fin else "dash", -4.5, 1.15 if is_fin else 1.35)
			_perform_melee_check(rad, dmg * (0.58 if is_fin else 0.42), kbh if is_fin else 3.5, kbv if is_fin else 4.2, stun if is_fin else 0.55, false, opens_ch, col, is_fin and breaks_g, is_fin and causes_kd)
		_attack_hit_done = (_multi_hit_stage >= 2)
		return true

	if _special_mode == "awk_yasuo_nightbringer_r":
		var y_off := rad * 0.55
		var y_eff := rad * 0.72 + 0.5
		while _multi_hit_stage < 3 and active_progress >= float(_multi_hit_stage) / 3.0:
			var idx := clampi(_multi_hit_stage, 0, 2)
			_multi_hit_stage += 1
			if idx == 0 and (_is_aiming() or _aim_was_active):
				var best_t: FighterBase = _aim_locked_target if (is_instance_valid(_aim_locked_target) and not _aim_locked_target.is_dead_or_respawning) else null
				if is_instance_valid(best_t):
					var blink_p := best_t.global_position - facing_dir * 1.15 + Vector3(0.0, 0.45, 0.0)
					blink_p = _find_safe_blink_pos(best_t.global_position, blink_p)
					blink_p.y = maxf(blink_p.y, 1.15)
					VfxHelper.spawn_burst(vfx_parent, global_position + Vector3(0.0, 1.0, 0.0), col, 0.38, 2.8, 0.22)
					global_position = blink_p
					velocity.y = 2.2
					var to_t := best_t.global_position - global_position
					to_t.y = 0.0
					if to_t.length_squared() > 0.01:
						facing_dir = to_t.normalized()
					_update_visual_facing()
			var is_fin := (idx == 2)
			var tilts := [40.0, -40.0, 86.0]
			var cx := global_position + Vector3(0.0, 0.95, 0.0) + facing_dir * y_off
			VfxHelper.spawn_slash_arc_exact(vfx_parent, cx, facing_dir, col, y_eff, 0.28, tilts[idx], "flame")
			if is_fin:
				VfxHelper.spawn_slash_arc_exact(vfx_parent, cx, facing_dir, Color(1.0, 0.82, 0.28), y_eff * 0.98, 0.28, -42.0, "flame")
				VfxHelper.spawn_flame_pillar(vfx_parent, cx * Vector3(1.0, 0.0, 1.0), 6.2, y_eff * 0.85, col, 0.44)
				VfxHelper.spawn_shockwave_ring_exact(vfx_parent, cx * Vector3(1.0, 0.0, 1.0) + Vector3(0.0, 0.16, 0.0), Color(1.0, 0.78, 0.24), y_eff, 0.32)
				_trigger_awakened_cam_impact(col, true, 0.86, 6.2)
			SfxHelper.play(vfx_parent, "hit_critical" if is_fin else "dash", -4.0 if is_fin else -5.5, 1.05 if is_fin else (1.18 + float(idx) * 0.16))
			var sub_d := dmg * (0.42 if is_fin else (0.30 if idx == 1 else 0.28))
			_perform_melee_check(rad, sub_d, kbh if is_fin else 1.4, kbv if is_fin else 3.4, stun if is_fin else 0.60, false, false, col, is_fin, is_fin, 0.0, is_fin and c_bounce, b_vy)
		_attack_hit_done = (_multi_hit_stage >= 3)
		return true

	if _special_mode == "awk_gravity_vortex_spin":
		facing_dir = facing_dir.rotated(Vector3.UP, 0.62)
		while _multi_hit_stage < 4 and active_progress >= float(_multi_hit_stage) / 4.0:
			var is_fin := (_multi_hit_stage == 3)
			_multi_hit_stage += 1
			VfxHelper.spawn_elemental_attack_vfx(vfx_parent, global_position + Vector3(0.0, 0.9, 0.0), facing_dir, "lightning_haki", rad, rad, col, is_fin, 0.0, 28.0 if is_fin else -16.0, 0.24)
			VfxHelper.spawn_shockwave_ring_exact(vfx_parent, global_position + Vector3(0.0, 0.16, 0.0), Color(1.0, 0.84, 0.28) if is_fin else col, rad, 0.26)
			if is_fin:
				VfxHelper.spawn_haki_lightning(vfx_parent, global_position + Vector3(0.0, 0.9, 0.0), rad, 8, 0.38)
				_trigger_awakened_cam_impact(col, false, 0.72, 5.2)
			SfxHelper.play(vfx_parent, "hit_heavy" if is_fin else "dash", -5.0, 0.92 + float(_multi_hit_stage) * 0.08)
			_perform_aoe_at(global_position + Vector3(0.0, 0.8, 0.0), rad, dmg * (0.40 if is_fin else 0.20), kbh if is_fin else 3.8, kbv if is_fin else 1.6, stun if is_fin else 0.36, false, col, is_fin and breaks_g, is_fin and causes_kd)
		_attack_hit_done = (_multi_hit_stage >= 4)
		return true

	# 2) Air dive slams (detonate on floor impact or end of active window)
	if _special_mode in [
		"awk_gravity_nebula_drop", "awk_yasuo_sky_rend",
		"awk_leesin_thunder_drop", "awk_zed_cosmic_drop", "awk_lux_starlight_drop"
	]:
		if not _attack_hit_done and (is_on_floor() or active_progress >= 0.94):
			_attack_hit_done = true
			var center := global_position
			var gm := _get_move_hitbox_metrics(_active_move, _special_mode)
			var dive_r := float(gm["eff_radius"])
			match _special_mode:
				"awk_gravity_nebula_drop":
					VfxHelper.spawn_double_shell_orb(vfx_parent, center + Vector3(0.0, 1.0, 0.0), dive_r, Color(1.0, 0.86, 0.28), col, 0.54)
					VfxHelper.spawn_haki_lightning(vfx_parent, center + Vector3(0.0, 0.9, 0.0), dive_r, 8, 0.40)
				"awk_yasuo_sky_rend":
					VfxHelper.spawn_dragon_twister(vfx_parent, center, dive_r * 0.64, 5.2, col, 0.60)
					VfxHelper.spawn_slash_arc_exact(vfx_parent, center + Vector3(0.0, 1.0, 0.0), facing_dir, Color(1.0, 0.78, 0.22), dive_r, 0.28, 36.0, "flame")
				"awk_leesin_thunder_drop":
					VfxHelper.spawn_lightning_bolt(vfx_parent, center + Vector3(0.0, 10.5, 0.0), center + Vector3(0.0, 0.2, 0.0), col, 8, 0.38)
					VfxHelper.spawn_haki_lightning(vfx_parent, center + Vector3(0.0, 0.9, 0.0), dive_r, 10, 0.42)
				"awk_zed_cosmic_drop":
					VfxHelper.spawn_shadow_clone_strike(vfx_parent, center + Vector3(0.0, 1.0, 0.0), facing_dir, col, 0.42)
					VfxHelper.spawn_slash_arc_exact(vfx_parent, center + Vector3(0.0, 1.0, 0.0), facing_dir, col, dive_r, 0.28, 42.0, "shadow_cyber")
					VfxHelper.spawn_slash_arc_exact(vfx_parent, center + Vector3(0.0, 1.0, 0.0), -facing_dir, Color(1.0, 0.55, 0.92), dive_r * 0.92, 0.28, -42.0, "shadow_cyber")
				"awk_lux_starlight_drop":
					VfxHelper.spawn_double_shell_orb(vfx_parent, center + Vector3(0.0, 1.0, 0.0), dive_r, Color.WHITE, col, 0.52)
					VfxHelper.spawn_floor_decal(vfx_parent, center, dive_r, "light", 2.6)
			VfxHelper.spawn_shockwave_ring_exact(vfx_parent, center + Vector3(0.0, 0.16, 0.0), col, dive_r, 0.34)
			VfxHelper.spawn_dust(vfx_parent, center, 6)
			_trigger_awakened_cam_impact(col, false, 0.74, 5.4)
			SfxHelper.play(vfx_parent, "ko", -4.5, 1.12)
			_perform_aoe_at(center, dive_r, dmg, kbh, kbv, stun, false, col, breaks_g, causes_kd, 0.0, c_bounce, b_vy, opens_ch)
			_attack_elapsed = windup + active
		return true

	# 3) Dash blitz / passthrough melee attacks (multi-afterimage trail + active hit check)
	if _special_mode in [
		"awk_cyber_dimension", "awk_cyber_overdrive_dash",
		"awk_yasuo_hellfire_dash", "awk_leesin_dragon_rush", "awk_zed_nebula_dash", "awk_lux_prism_rush"
	]:
		var yaw := atan2(facing_dir.x, facing_dir.z)
		if _multi_hit_stage < 4 and active_progress >= float(_multi_hit_stage) / 4.0:
			_multi_hit_stage += 1
			VfxHelper.spawn_afterimage(vfx_parent, global_position + Vector3(0.0, 0.85, 0.0), 0.38, 1.68, col, yaw, 0.52)
			if _special_mode == "awk_zed_nebula_dash":
				VfxHelper.spawn_shadow_clone_strike(vfx_parent, global_position + Vector3(0.0, 1.0, 0.0), facing_dir, col, 0.32)
		if not _attack_hit_done and (active_progress >= 0.35 or _special_mode == "awk_cyber_dimension"):
			var d_off := rad * 0.55
			var d_eff := rad * 0.72 + 0.5
			var hit := _perform_melee_check(rad, dmg, kbh, kbv, stun, false, opens_ch, col, breaks_g, causes_kd, 0.0, c_bounce, b_vy)
			if hit or active_progress >= 0.65:
				_attack_hit_done = true
				var cx := global_position + Vector3(0.0, 1.0, 0.0) + facing_dir * d_off
				var ring_pos := cx * Vector3(1.0, 0.0, 1.0) + Vector3(0.0, maxf(global_position.y, 0.0) + 0.16, 0.0)
				match _special_mode:
					"awk_cyber_dimension":
						VfxHelper.spawn_slash_arc_exact(vfx_parent, cx, facing_dir, Color(0.24, 0.96, 1.0), d_eff, 0.28, 36.0, "shadow_cyber")
						VfxHelper.spawn_slash_arc_exact(vfx_parent, cx, facing_dir, col, d_eff * 0.98, 0.28, -36.0, "shadow_cyber")
						VfxHelper.spawn_double_shell_orb(vfx_parent, cx, d_eff * 0.85, Color.WHITE, col, 0.44)
						VfxHelper.spawn_haki_lightning(vfx_parent, cx, d_eff, 10, 0.46)
						_trigger_awakened_cam_impact(col, true, 0.86, 6.2)
					"awk_cyber_overdrive_dash":
						VfxHelper.spawn_elemental_attack_vfx(vfx_parent, global_position + Vector3(0.0, 0.95, 0.0), facing_dir, "shadow_cyber", d_off + d_eff, d_eff, col, true, d_off, 22.0, 0.24)
					"awk_yasuo_hellfire_dash":
						VfxHelper.spawn_dragon_twister(vfx_parent, ring_pos, d_eff * 0.62, 4.6, col, 0.50)
						VfxHelper.spawn_slash_arc_exact(vfx_parent, cx, facing_dir, col, d_eff, 0.26, 20.0, "flame")
					"awk_leesin_dragon_rush":
						VfxHelper.spawn_haki_lightning(vfx_parent, cx, d_eff, 9, 0.40)
						VfxHelper.spawn_elemental_attack_vfx(vfx_parent, global_position + Vector3(0.0, 0.95, 0.0), facing_dir, "lightning_haki", d_off + d_eff, d_eff, col, true, d_off, 14.0, 0.24)
					"awk_zed_nebula_dash":
						VfxHelper.spawn_slash_arc_exact(vfx_parent, cx, facing_dir, col, d_eff, 0.26, 38.0, "shadow_cyber")
					"awk_lux_prism_rush":
						var lo := _get_attack_emit_transform().origin
						var d_reach := d_off + d_eff
						var lf := clampf((lo - global_position).dot(facing_dir), 0.0, d_reach * 0.5)
						VfxHelper.spawn_energy_beam(vfx_parent, lo, facing_dir, maxf(1.2, d_reach - lf), clampf(d_eff * 0.44, 0.48, 0.92), Color.WHITE, col, 0.42)
				VfxHelper.spawn_shockwave_ring_exact(vfx_parent, ring_pos, col, d_eff, 0.30)
				SfxHelper.play(vfx_parent, "ko" if is_ult else "hit_heavy", -4.0, 1.10)
				if not is_ult:
					_trigger_awakened_cam_impact(col, false, 0.64, 5.0)
		return true

	# 4) Generic 7C/7D awakened skills (multi-hit / dive / projectile / line / aoe / melee)
	if not (_special_mode in [
		"awk_cyber_orbital", "awk_cyber_meteor_rain",
		"awk_gravity_blackhole", "awk_gravity_earthshatter", "awk_gravity_meteor_impact",
		"awk_yasuo_crimson_tornado",
		"awk_leesin_storm_sonic", "awk_leesin_thunder_resonate", "awk_leesin_storm_rage",
		"awk_zed_galaxy_shuriken", "awk_zed_shadow_cross", "awk_zed_galaxy_mark",
		"awk_lux_cosmic_bind", "awk_lux_singularity", "awk_lux_super_spark"
	]):
		return _execute_generic_awakened_active_frames(windup, active, active_progress, dmg, kbh, kbv, stun, rad, col, slot, breaks_g, causes_kd, opens_ch, c_bounce, b_vy, elem_id, is_ult)

	# 5) Single-burst bespoke LoL/Orig awakened skills
	if _attack_hit_done:
		return true
	_attack_hit_done = true
	_multi_hit_stage = maxi(_multi_hit_stage, 1)

	match _special_mode:
		"awk_cyber_orbital":
			var om := _get_move_hitbox_metrics(_active_move, "awk_cyber_orbital")
			var o_len := float(om["length"])
			var o_wid := float(om["half_width"])
			var orig := _get_attack_emit_transform().origin
			var fwd_o := clampf((orig - global_position).dot(facing_dir), 0.0, o_len * 0.35)
			var vis_len := maxf(2.0, o_len - fwd_o)
			var end_p := orig + facing_dir * vis_len
			VfxHelper.spawn_energy_beam(vfx_parent, orig, facing_dir, vis_len, o_wid / 1.15, Color(0.92, 1.0, 1.0), col, 0.46)
			VfxHelper.spawn_final_spark_beam(vfx_parent, orig, facing_dir, vis_len, o_wid * 0.65, Color(1.0, 0.88, 0.28), 0.42)
			VfxHelper.spawn_lightning_bolt(vfx_parent, end_p + Vector3(0.0, 9.0, 0.0), end_p, col, 7, 0.34)
			VfxHelper.spawn_floor_decal(vfx_parent, global_position + facing_dir * (o_len * 0.46), o_wid * 1.4, "light", 2.2)
			VfxHelper.spawn_shockwave_ring_exact(vfx_parent, orig + facing_dir * 1.5, col, o_wid * 1.2, 0.28)
			_trigger_awakened_cam_impact(col, false, 0.72, 5.2)
			SfxHelper.play(vfx_parent, "guard_break", -4.0, 1.22)
			_perform_line_pierce(o_len, o_wid, dmg, kbh, kbv, stun, col, breaks_g, causes_kd)
			return true

		"awk_cyber_meteor_rain":
			for deg in [-28.0, -14.0, 0.0, 14.0, 28.0]:
				var dir := (facing_dir.rotated(Vector3.UP, deg_to_rad(deg)) + Vector3(0.0, -0.35, 0.0)).normalized()
				_spawn_custom_projectile(CombatProjectile.ProjKind.CYBER_WAVE, dir, 25.0, 1.45, dmg * 0.34, kbh, kbv, stun, breaks_g, 5.0, causes_kd, 0.0, 0.0, "cyber_plasma_slash")
			VfxHelper.spawn_burst(vfx_parent, global_position + Vector3(0.0, 1.3, 0.0), col, 0.55, 3.2, 0.26)
			SfxHelper.play(vfx_parent, "special", -5.0, 1.35)
			return true

		"awk_gravity_blackhole":
			var bm := _get_move_hitbox_metrics(_active_move, "awk_gravity_blackhole")
			var bh_rad := float(bm["eff_radius"])
			var center := _get_locked_aim_point(float(bm["aim_default"]))
			VfxHelper.spawn_double_shell_orb(vfx_parent, center + Vector3(0.0, 1.1, 0.0), bh_rad * 0.65, Color(0.06, 0.02, 0.14), Color(1.0, 0.84, 0.28), 0.56)
			VfxHelper.spawn_shockwave_ring_exact(vfx_parent, center + Vector3(0.0, 0.22, 0.0), col, bh_rad, 0.34)
			VfxHelper.spawn_shockwave_ring_exact(vfx_parent, center + Vector3(0.0, 0.70, 0.0), Color(1.0, 0.86, 0.28), bh_rad * 0.6, 0.26)
			SfxHelper.play(vfx_parent, "ukemi", -4.5, 0.72)
			for node in get_tree().get_nodes_in_group("fighters").duplicate():
				if node == self or not is_instance_valid(node) or is_allied_with(node):
					continue
				var target := node as FighterBase
				if target == null or target.is_dead_or_respawning:
					continue
				if center.distance_to(target.global_position) <= bh_rad:
					var pull_dir := (global_position - target.global_position)
					pull_dir.y = 0.0
					if pull_dir.length_squared() < 0.01:
						pull_dir = -facing_dir
					var landed := target.receive_hit(self, dmg, pull_dir.normalized(), kbh, kbv, stun, col, false, causes_kd, opens_ch, false, 8.0, true)
					if landed:
						on_attack_landed(false, target, opens_ch)
			return true

		"awk_gravity_earthshatter":
			var em := _get_move_hitbox_metrics(_active_move, "awk_gravity_earthshatter")
			var es_rad := float(em["eff_radius"])
			var slam_pos := global_position + facing_dir * float(em["center_offset"])
			VfxHelper.spawn_double_shell_orb(vfx_parent, slam_pos + Vector3(0.0, 0.7, 0.0), es_rad, Color(1.0, 0.86, 0.30), col, 0.46)
			VfxHelper.spawn_haki_lightning(vfx_parent, slam_pos + Vector3(0.0, 0.9, 0.0), es_rad, 9, 0.40)
			VfxHelper.spawn_floor_decal(vfx_parent, slam_pos, es_rad, "light", 2.4)
			VfxHelper.spawn_shockwave_ring_exact(vfx_parent, slam_pos + Vector3(0.0, 0.16, 0.0), col, es_rad, 0.32)
			_trigger_awakened_cam_impact(col, false, 0.74, 5.4)
			SfxHelper.play(vfx_parent, "guard_break", -4.0, 0.82)
			_perform_aoe_at(slam_pos, es_rad, dmg, kbh, kbv, stun, false, col, breaks_g, causes_kd, 0.0, c_bounce, b_vy)
			return true

		"awk_gravity_meteor_impact":
			var mm := _get_move_hitbox_metrics(_active_move, "awk_gravity_meteor_impact")
			var m_rad := float(mm["eff_radius"])
			var target_p := _get_locked_aim_point(float(mm["aim_default"]))
			VfxHelper.spawn_double_shell_orb(vfx_parent, target_p + Vector3(0.0, 1.5, 0.0), m_rad, Color(0.14, 0.04, 0.24), col, 0.68)
			VfxHelper.spawn_energy_dome(vfx_parent, target_p, m_rad, Color(0.72, 0.36, 1.0), 0.62)
			VfxHelper.spawn_flame_pillar(vfx_parent, target_p, 7.6, m_rad * 0.85, col, 0.56)
			VfxHelper.spawn_haki_lightning(vfx_parent, target_p + Vector3(0.0, 1.0, 0.0), m_rad, 12, 0.48)
			VfxHelper.spawn_floor_decal(vfx_parent, target_p, m_rad, "magma", 3.0)
			VfxHelper.spawn_shockwave_ring_exact(vfx_parent, target_p + Vector3(0.0, 0.18, 0.0), col, m_rad, 0.38)
			_trigger_awakened_cam_impact(col, true, 0.90, 6.6)
			SfxHelper.play(vfx_parent, "ko", -3.0, 0.76)
			_perform_aoe_at(target_p, m_rad, dmg, kbh, kbv, stun, false, col, true, true, 0.0, c_bounce, b_vy)
			return true

		"awk_yasuo_crimson_tornado":
			var ym := _get_move_hitbox_metrics(_active_move, "awk_yasuo_crimson_tornado")
			var y_len := float(ym["length"])
			var y_wid := float(ym["half_width"])
			VfxHelper.spawn_tornado_vortex(vfx_parent, global_position + Vector3(0.0, 0.1, 0.0), facing_dir, y_len, col, 0.62)
			VfxHelper.spawn_flame_pillar(vfx_parent, global_position + facing_dir * 2.4, 4.6, y_wid, col, 0.36)
			VfxHelper.spawn_shockwave_ring_exact(vfx_parent, global_position + Vector3(0.0, 0.18, 0.0) + facing_dir * 1.4, col, y_wid, 0.28)
			SfxHelper.play(vfx_parent, "dash", -4.0, 0.82)
			_perform_line_pierce(y_len, y_wid, dmg, kbh, kbv, stun, col, false, false, opens_ch)
			return true

		"awk_leesin_storm_sonic":
			var muzzle := _get_attack_emit_transform("right_hand").origin + facing_dir * 0.18
			VfxHelper.spawn_shockwave_ring_exact(vfx_parent, muzzle, col, 2.8, 0.24)
			VfxHelper.spawn_haki_lightning(vfx_parent, muzzle, 2.4, 6, 0.28)
			SfxHelper.play(vfx_parent, "dash", -4.5, 1.44)
			_spawn_custom_projectile(CombatProjectile.ProjKind.SONIC_WAVE, facing_dir, 34.0, 1.30, dmg, kbh, kbv, stun, false, 6.0, false, 4.5, 0.0, "leesin_sonic")
			return true

		"awk_leesin_thunder_resonate":
			var lm := _get_move_hitbox_metrics(_active_move, "awk_leesin_thunder_resonate")
			var l_rad := float(lm["eff_radius"])
			VfxHelper.spawn_shockwave_ring_exact(vfx_parent, global_position + Vector3(0.0, 0.14, 0.0), col, l_rad, 0.34)
			VfxHelper.spawn_shockwave_ring_exact(vfx_parent, global_position + Vector3(0.0, 0.26, 0.0), Color(1.0, 0.86, 0.28), l_rad * 0.78, 0.28)
			for deg_i in 8:
				var bdir := Vector3.RIGHT.rotated(Vector3.UP, deg_to_rad(float(deg_i) * 45.0))
				VfxHelper.spawn_lightning_bolt(vfx_parent, global_position + Vector3(0.0, 0.4, 0.0), global_position + bdir * l_rad + Vector3(0.0, 0.22, 0.0), col, 5, 0.26)
			VfxHelper.spawn_haki_lightning(vfx_parent, global_position + Vector3(0.0, 0.9, 0.0), l_rad, 10, 0.40)
			_trigger_awakened_cam_impact(col, false, 0.72, 5.2)
			SfxHelper.play(vfx_parent, "guard_break", -3.5, 1.05)
			for node in get_tree().get_nodes_in_group("fighters").duplicate():
				if node == self or not is_instance_valid(node) or is_allied_with(node):
					continue
				var target := node as FighterBase
				if target == null or target.is_dead_or_respawning:
					continue
				if global_position.distance_to(target.global_position + Vector3(0.0, 0.8, 0.0)) <= l_rad:
					var kb_dir := target.global_position - global_position
					kb_dir.y = 0.0
					kb_dir = kb_dir.normalized() if kb_dir.length_squared() >= 0.001 else facing_dir
					var landed := target.receive_hit(self, dmg, kb_dir, kbh, kbv, stun, col, breaks_g, causes_kd, false, false, 8.0, true)
					if landed:
						target.apply_slow(3.5, 0.55)
						on_attack_landed(false, target, false)
			return true

		"awk_leesin_storm_rage":
			var dk_raw := rad
			var dk_off := dk_raw * 0.55
			var dk_eff := dk_raw * 0.72 + 0.5
			var kpos := global_position + Vector3(0.0, 1.0, 0.0) + facing_dir * dk_off
			VfxHelper.spawn_slash_arc_exact(vfx_parent, kpos, facing_dir, col, dk_eff, 0.30, -14.0, "lightning_haki")
			VfxHelper.spawn_slash_arc_exact(vfx_parent, kpos + Vector3(0.0, 0.22, 0.0), facing_dir, Color(0.32, 0.92, 1.0), dk_eff * 0.96, 0.30, 18.0, "lightning_haki")
			VfxHelper.spawn_haki_lightning(vfx_parent, kpos, dk_eff, 12, 0.46)
			VfxHelper.spawn_shockwave_ring_exact(vfx_parent, kpos * Vector3(1.0, 0.0, 1.0) + Vector3(0.0, 0.16, 0.0), Color(0.36, 0.94, 1.0), dk_eff, 0.34)
			_trigger_awakened_cam_impact(col, true, 0.90, 6.6)
			SfxHelper.play(vfx_parent, "ko", -3.0, 1.06)
			var hit_origin := global_position + Vector3(0.0, 0.9, 0.0) + facing_dir * dk_off
			for node in get_tree().get_nodes_in_group("fighters").duplicate():
				if node == self or not is_instance_valid(node) or is_allied_with(node):
					continue
				var target := node as FighterBase
				if target == null or target.is_dead_or_respawning:
					continue
				var flat_to_t := Vector3(target.global_position.x - global_position.x, 0.0, target.global_position.z - global_position.z)
				var flat_d := flat_to_t.length()
				if flat_d > 0.75 and facing_dir.dot(flat_to_t / flat_d) < -0.20:
					continue
				if hit_origin.distance_to(target.global_position + Vector3(0.0, 0.9, 0.0)) <= dk_eff:
					var kb_dir := flat_to_t.normalized() if flat_to_t.length_squared() >= 0.001 else facing_dir
					var landed := target.receive_hit(self, dmg, kb_dir, kbh, kbv, stun, col, true, true, false, false, 8.0, false)
					if landed:
						target._dragon_kick_bowling_timer = 0.95
						target._dragon_kick_kicker = self
						target._dragon_kick_hit_ids = [target.get_instance_id()]
						on_attack_landed(false, target, false)
			return true

		"awk_zed_galaxy_shuriken":
			for deg in [-12.0, 0.0, 12.0]:
				var d := facing_dir.rotated(Vector3.UP, deg_to_rad(deg))
				_spawn_custom_projectile(CombatProjectile.ProjKind.SHURIKEN, d, 35.0, 1.20, dmg * 0.42, kbh, kbv, stun, false, 5.5, true, 0.0, 0.0, "zed_shuriken")
			var right_v := facing_dir.cross(Vector3.UP).normalized()
			var target_p := _get_locked_aim_point(6.0)
			VfxHelper.spawn_shadow_clone_rush(vfx_parent, global_position - right_v * 1.6, target_p, col)
			VfxHelper.spawn_shadow_clone_rush(vfx_parent, global_position + right_v * 1.6, target_p, Color(1.0, 0.42, 0.85))
			VfxHelper.spawn_slash_arc_exact(vfx_parent, global_position + Vector3(0.0, 1.0, 0.0) + facing_dir * 1.4, facing_dir, col, 2.6, 0.22, 14.0, "shadow_cyber")
			SfxHelper.play(vfx_parent, "dash", -5.0, 1.50)
			return true

		"awk_zed_shadow_cross":
			var zm := _get_move_hitbox_metrics(_active_move, "awk_zed_shadow_cross")
			var z_rad := float(zm["eff_radius"])
			var zc := global_position + Vector3(0.0, 1.0, 0.0)
			VfxHelper.spawn_shadow_clone_strike(vfx_parent, zc + facing_dir * 1.2, facing_dir, col, 0.36)
			VfxHelper.spawn_slash_arc_exact(vfx_parent, zc, facing_dir, col, z_rad, 0.26, 26.0, "shadow_cyber")
			VfxHelper.spawn_slash_arc_exact(vfx_parent, zc, -facing_dir, Color(1.0, 0.46, 0.88), z_rad, 0.26, -26.0, "shadow_cyber")
			VfxHelper.spawn_shockwave_ring_exact(vfx_parent, global_position + Vector3(0.0, 0.18, 0.0), col, z_rad, 0.30)
			_trigger_awakened_cam_impact(col, false, 0.68, 5.0)
			SfxHelper.play(vfx_parent, "hit_heavy", -4.0, 1.30)
			_perform_aoe_at(global_position, z_rad, dmg, kbh, kbv, stun, false, col, breaks_g, causes_kd)
			return true

		"awk_zed_galaxy_mark":
			var zrm := _get_move_hitbox_metrics(_active_move, "awk_zed_galaxy_mark")
			var zr_rad := float(zrm["eff_radius"])
			var aim_t: FighterBase = _aim_locked_target if ((_is_aiming() or _aim_was_active) and is_instance_valid(_aim_locked_target) and not _aim_locked_target.is_dead_or_respawning) else null
			var target_p := aim_t.global_position if is_instance_valid(aim_t) else _get_locked_aim_point(float(zrm["aim_default"]))
			var right_v := facing_dir.cross(Vector3.UP).normalized()
			VfxHelper.spawn_shadow_clone_rush(vfx_parent, target_p - right_v * 3.4 - facing_dir * 1.5, target_p, col)
			VfxHelper.spawn_shadow_clone_rush(vfx_parent, target_p + right_v * 3.4 - facing_dir * 1.5, target_p, Color(1.0, 0.42, 0.88))
			VfxHelper.spawn_shadow_clone_rush(vfx_parent, target_p + facing_dir * 3.2, target_p, Color(0.24, 0.06, 0.32))
			if is_instance_valid(aim_t):
				var behind_p := _find_safe_blink_pos(aim_t.global_position, aim_t.global_position - aim_t.facing_dir * 1.5)
				global_position = behind_p
				facing_dir = aim_t.global_position - global_position
				facing_dir.y = 0.0
				if facing_dir.length_squared() > 0.01:
					facing_dir = facing_dir.normalized()
				_update_visual_facing()
			var dx := target_p + Vector3(0.0, 1.0, 0.0)
			VfxHelper.spawn_slash_arc_exact(vfx_parent, dx, facing_dir, col, zr_rad, 0.30, 44.0, "shadow_cyber")
			VfxHelper.spawn_slash_arc_exact(vfx_parent, dx, facing_dir, Color(1.0, 0.45, 0.88), zr_rad, 0.30, -44.0, "shadow_cyber")
			VfxHelper.spawn_double_shell_orb(vfx_parent, dx, zr_rad * 0.92, Color(0.18, 0.04, 0.28), col, 0.56)
			VfxHelper.spawn_haki_lightning(vfx_parent, dx, zr_rad, 10, 0.44)
			VfxHelper.spawn_shockwave_ring_exact(vfx_parent, target_p + Vector3(0.0, 0.18, 0.0), col, zr_rad, 0.36)
			_trigger_awakened_cam_impact(col, true, 0.88, 6.4)
			SfxHelper.play(vfx_parent, "ko", -3.0, 1.24)
			_perform_aoe_at(target_p, zr_rad, dmg, kbh, kbv, stun, false, col, true, true, 0.0, c_bounce, b_vy)
			return true

		"awk_lux_cosmic_bind":
			var qm := _get_move_hitbox_metrics(_active_move, "awk_lux_cosmic_bind")
			var l_len := float(qm["length"])
			var l_wid := float(qm["half_width"])
			var orig := _get_attack_emit_transform().origin
			var fwd_o := clampf((orig - global_position).dot(facing_dir), 0.0, l_len * 0.38)
			var vis_l := maxf(1.6, l_len - fwd_o)
			var end_p := orig + facing_dir * vis_l
			VfxHelper.spawn_light_beam(vfx_parent, orig, end_p, clampf(l_wid * 0.46, 0.42, 0.68), 0.40)
			VfxHelper.spawn_final_spark_beam(vfx_parent, orig, facing_dir, vis_l, l_wid * 0.42, col, 0.34)
			VfxHelper.spawn_shockwave_ring_exact(vfx_parent, orig + facing_dir * 2.0, col, l_wid * 1.1, 0.26)
			SfxHelper.play(vfx_parent, "special", -4.5, 1.48)
			_perform_line_pierce(l_len, l_wid, dmg, kbh, kbv, stun, col, false, false, false, FREEZE_MAX_DURATION)
			return true

		"awk_lux_singularity":
			var e_rad := 4.6
			var muzzle_p := global_position + Vector3(0.0, 0.95, 0.0) + facing_dir * 1.15
			VfxHelper.spawn_burst(vfx_parent, muzzle_p, col, 0.44, 2.5, 0.26)
			VfxHelper.spawn_shockwave_ring_exact(vfx_parent, global_position + Vector3(0.0, 0.16, 0.0) + facing_dir * 1.15, col, 2.3, 0.26)
			_trigger_awakened_cam_impact(col, false, 0.56, 4.4)
			SfxHelper.play(vfx_parent, "guard_break", -3.5, 1.32)
			_spawn_custom_projectile(CombatProjectile.ProjKind.ESPER_WAVE, facing_dir, 21.0, 1.25, dmg, kbh, kbv, stun, breaks_g, 0.0, causes_kd, 0.0, e_rad, "lux_singularity", 0.54, false)
			return true

		"awk_lux_super_spark":
			var fm := _get_move_hitbox_metrics(_active_move, "awk_lux_super_spark")
			var f_len := float(fm["length"])
			var f_wid := float(fm["half_width"])
			var beam_o := _get_attack_emit_transform().origin
			var b_fwd := clampf((beam_o - global_position).dot(facing_dir), 0.0, f_len * 0.35)
			var b_vis := maxf(2.2, f_len - b_fwd)
			VfxHelper.spawn_final_spark_beam(vfx_parent, beam_o, facing_dir, b_vis, f_wid / 1.04, col, 0.62)
			VfxHelper.spawn_energy_beam(vfx_parent, beam_o, facing_dir, b_vis, f_wid * 0.55, Color.WHITE, Color(0.88, 0.65, 1.0), 0.56)
			VfxHelper.spawn_floor_decal(vfx_parent, global_position + facing_dir * (f_len * 0.45), f_wid * 1.55, "light", 3.0)
			VfxHelper.spawn_haki_lightning(vfx_parent, beam_o + facing_dir * 2.5, f_wid * 1.35, 10, 0.42)
			VfxHelper.spawn_shockwave_ring_exact(vfx_parent, beam_o + facing_dir * 1.6, col, f_wid * 1.2, 0.36)
			_trigger_awakened_cam_impact(col, true, 0.92, 6.8)
			SfxHelper.play(vfx_parent, "ko", -2.5, 1.32)
			_perform_line_pierce(f_len, f_wid, dmg, kbh, kbv, stun, col, true, true)
			return true

		_:
			return true
	return true

func _spawn_awakened_aoe_vfx(center: Vector3, a_rad: float, elem_id: String, col: Color, is_ult: bool, freeze_t: float) -> void:
	if freeze_t > 0.0 or elem_id == "ice":
		VfxHelper.spawn_ice_spikes(vfx_parent, center, 14 if is_ult else 9, a_rad, 0.58)
		VfxHelper.spawn_energy_dome(vfx_parent, center, a_rad * 0.92, col, 0.44)
	elif elem_id in ["flame", "magma"]:
		VfxHelper.spawn_flame_pillar(vfx_parent, center, 7.2 if is_ult else 5.0, a_rad * 0.92, col, 0.52)
		VfxHelper.spawn_floor_decal(vfx_parent, center, a_rad, "magma", 2.4 if is_ult else 1.6)
	elif elem_id == "lightning_haki":
		VfxHelper.spawn_haki_lightning(vfx_parent, center + Vector3(0.0, 0.9, 0.0), a_rad, 10 if is_ult else 7, 0.42)
		VfxHelper.spawn_double_shell_orb(vfx_parent, center + Vector3(0.0, 1.0, 0.0), a_rad * 0.85, Color.WHITE, col, 0.46)
	elif elem_id == "wind_blade":
		VfxHelper.spawn_dragon_twister(vfx_parent, center, a_rad * 0.62, 5.4 if is_ult else 4.0, col, 0.56)
		VfxHelper.spawn_double_shell_orb(vfx_parent, center + Vector3(0.0, 1.0, 0.0), a_rad * 0.72, Color.WHITE, col, 0.42)
	else:
		VfxHelper.spawn_double_shell_orb(vfx_parent, center + Vector3(0.0, 1.0, 0.0), a_rad, Color.WHITE, col, 0.50)
		VfxHelper.spawn_energy_dome(vfx_parent, center, a_rad * 0.90, col, 0.44)
	VfxHelper.spawn_shockwave_ring_exact(vfx_parent, center + Vector3(0.0, 0.16, 0.0), col, a_rad, 0.34 if is_ult else 0.28)

func _resolve_awakened_proj_kind(raw_pk: int, elem_id: String) -> CombatProjectile.ProjKind:
	if raw_pk >= 0 and raw_pk <= int(CombatProjectile.ProjKind.TORNADO_MINI):
		return raw_pk as CombatProjectile.ProjKind
	match elem_id:
		"flame", "magma":
			return CombatProjectile.ProjKind.FIRE_BALL
		"ice", "ice_prism":
			return CombatProjectile.ProjKind.ICE_SPEAR
		"wind_blade":
			return CombatProjectile.ProjKind.TORNADO_MINI
		"lightning_haki":
			return CombatProjectile.ProjKind.LIGHT_BOLT
		"shadow_cyber":
			return CombatProjectile.ProjKind.CYBER_WAVE
		_:
			return CombatProjectile.ProjKind.ESPER_WAVE

func _execute_generic_awakened_active_frames(
	windup: float,
	active: float,
	active_progress: float,
	dmg: float,
	kbh: float,
	kbv: float,
	stun: float,
	rad: float,
	col: Color,
	slot: String,
	breaks_g: bool,
	causes_kd: bool,
	opens_ch: bool,
	c_bounce: bool,
	b_vy: float,
	elem_id: String,
	is_ult: bool
) -> bool:
	var freeze_t := minf(float(_active_move.get("inflict_freeze", 0.0)), FREEZE_MAX_DURATION)
	var gm := _get_move_hitbox_metrics(_active_move, _special_mode)
	var shape := str(_active_move.get("shape", str(gm.get("shape", "melee"))))
	var spawns_proj := bool(_active_move.get("spawns_projectile", false))
	var hit_cnt := maxi(1, int(_active_move.get("hits", 1)))
	var weights: Array = _active_move.get("hit_weights", [])
	var step_imp := float(_active_move.get("step_in_impulse", 1.0))
	var motion_s := str(_active_move.get("motion_style", ""))

	# A) Aerial Dive Slams (wait until ground impact or end of active window)
	if slot == "j_x" and not spawns_proj and step_imp > 0.5 and motion_s in ["air_dive_kick", "overhead_slam"]:
		if not _attack_hit_done and (is_on_floor() or active_progress >= 0.90):
			_attack_hit_done = true
			_multi_hit_stage = maxi(_multi_hit_stage, 1)
			var center := global_position
			var d_rad := maxf(float(gm["eff_radius"]), float(_active_move.get("aoe_radius", rad)))
			_spawn_awakened_aoe_vfx(center, d_rad, elem_id, col, is_ult, freeze_t)
			VfxHelper.spawn_dust(vfx_parent, center, 6)
			_trigger_awakened_cam_impact(col, is_ult, 0.78 if is_ult else 0.70, 5.8 if is_ult else 5.2)
			SfxHelper.play(vfx_parent, "ko" if is_ult else "hit_heavy", -4.0, 1.10)
			_perform_aoe_at(center, d_rad, dmg, kbh, kbv, stun, false, col, breaks_g, causes_kd, freeze_t, c_bounce, b_vy, opens_ch)
			_attack_elapsed = windup + active
		return true

	# B) Multi-hit non-projectile combos (e.g., 7C/7D rapid rushes, storms, barrages)
	if hit_cnt >= 2 and not spawns_proj:
		var is_dash := (slot == "d_x" or bool(_active_move.get("passthrough", false)) or float(_active_move.get("dash_speed", 0.0)) > 1.0 or step_imp >= 14.0)
		var yaw := atan2(facing_dir.x, facing_dir.z)
		while _multi_hit_stage < hit_cnt and active_progress >= float(_multi_hit_stage) / float(hit_cnt):
			var idx := _multi_hit_stage
			_multi_hit_stage += 1
			var is_fin := (idx == hit_cnt - 1)
			var wt := float(weights[idx]) if idx < weights.size() else (1.0 / float(hit_cnt))
			var sub_d := dmg * wt
			var sub_kbh := kbh if is_fin else minf(kbh * 0.28, 3.8)
			var sub_kbv := kbv if is_fin else minf(kbv * 0.40, 2.0)
			var sub_stun := stun if is_fin else minf(stun * 0.55, 0.42)
			var st_freeze := freeze_t if (is_fin or freeze_t > 0.0) else 0.0
			if is_dash:
				VfxHelper.spawn_afterimage(vfx_parent, global_position + Vector3(0.0, 0.85, 0.0), 0.36, 1.65, col, yaw, 0.46)
			if shape == "line":
				var l_len := float(gm["length"])
				var l_wid := float(gm["half_width"])
				var orig := _get_attack_emit_transform().origin
				var vis_l := maxf(2.0, l_len - clampf((orig - global_position).dot(facing_dir), 0.0, l_len * 0.35))
				VfxHelper.spawn_energy_beam(vfx_parent, orig, facing_dir, vis_l, clampf(l_wid * 0.72, 0.55, 2.2), Color.WHITE, col, 0.40 if is_fin else 0.24)
				if is_fin:
					VfxHelper.spawn_shockwave_ring_exact(vfx_parent, orig + facing_dir * 1.5, col, l_wid * 1.15, 0.30)
					_trigger_awakened_cam_impact(col, is_ult, 0.84 if is_ult else 0.66, 6.0 if is_ult else 4.9)
					SfxHelper.play(vfx_parent, "ko" if is_ult else "hit_heavy", -4.0, 1.08)
				else:
					SfxHelper.play(vfx_parent, "hit_light", -6.5, 1.12 + float(idx) * 0.05)
				_perform_line_pierce(l_len, l_wid, sub_d, sub_kbh, sub_kbv, sub_stun, col, is_fin and breaks_g, is_fin and causes_kd, is_fin and opens_ch, st_freeze, is_fin and c_bounce, b_vy)
			elif shape == "aoe":
				var a_rad := float(gm["eff_radius"])
				var aim_d := float(gm["aim_default"])
				var c_mode := str(gm.get("center_mode", "self"))
				var center := global_position if (c_mode == "self" or slot == "j_x" or aim_d <= 0.5) else (global_position + facing_dir * float(gm.get("center_offset", 2.2)) if c_mode == "front" else _get_locked_aim_point(aim_d))
				if idx == 0 or is_fin:
					_spawn_awakened_aoe_vfx(center, a_rad, elem_id, col, is_ult and is_fin, st_freeze)
				else:
					VfxHelper.spawn_shockwave_ring_exact(vfx_parent, center + Vector3(0.0, 0.16, 0.0), col, a_rad * 0.85, 0.22)
				if is_fin:
					_trigger_awakened_cam_impact(col, is_ult, 0.86 if is_ult else 0.68, 6.2 if is_ult else 5.0)
					SfxHelper.play(vfx_parent, "ko" if is_ult else "hit_heavy", -4.0, 1.04)
				else:
					SfxHelper.play(vfx_parent, "hit_light", -6.5, 1.08 + float(idx) * 0.05)
				_perform_aoe_at(center, a_rad, sub_d, sub_kbh, sub_kbv, sub_stun, false, col, is_fin and breaks_g, is_fin and causes_kd, st_freeze, is_fin and c_bounce, b_vy, is_fin and opens_ch)
			else:
				var m_rad := float(_active_move.get("radius", rad))
				var tilt := -22.0 + float(idx % 3) * 22.0
				var m_cx := global_position + Vector3(0.0, 0.95, 0.0) + facing_dir * (m_rad * 0.55)
				VfxHelper.spawn_elemental_attack_vfx(vfx_parent, global_position + Vector3(0.0, 0.95, 0.0), facing_dir, elem_id, m_rad * 1.25, m_rad * 0.80, col, is_fin, m_rad * 0.50, tilt, 0.22)
				if is_fin:
					VfxHelper.spawn_shockwave_ring_exact(vfx_parent, m_cx * Vector3(1.0, 0.0, 1.0) + Vector3(0.0, 0.16, 0.0), col, m_rad * 0.85, 0.28)
					_trigger_awakened_cam_impact(col, is_ult, 0.82 if is_ult else 0.65, 5.8 if is_ult else 4.8)
					SfxHelper.play(vfx_parent, "ko" if is_ult else "hit_heavy", -4.0, 1.06)
				else:
					SfxHelper.play(vfx_parent, "hit_light", -6.5, 1.12 + float(idx) * 0.05)
				_perform_melee_check(m_rad, sub_d, sub_kbh, sub_kbv, sub_stun, false, is_fin and opens_ch, col, is_fin and breaks_g, is_fin and causes_kd, st_freeze, is_fin and c_bounce, b_vy)
		_attack_hit_done = (_multi_hit_stage >= hit_cnt)
		return true

	# C) Single-burst or projectile generic execution
	if _attack_hit_done:
		return true
	_attack_hit_done = true
	_multi_hit_stage = maxi(_multi_hit_stage, 1)

	if spawns_proj:
		var raw_pcnt := int(_active_move.get("proj_count", 0))
		var p_cnt := maxi(1, raw_pcnt if raw_pcnt > 0 else hit_cnt)
		var pk := _resolve_awakened_proj_kind(int(_active_move.get("proj_kind", -1)), elem_id)
		var p_spd := float(_active_move.get("proj_speed", 0.0))
		if p_spd <= 1.0:
			p_spd = 28.0
		var p_homing := float(_active_move.get("proj_homing", 0.0))
		if p_homing <= 0.0:
			p_homing = 4.5
		var p_spread := float(_active_move.get("proj_spread_deg", 0.0))
		var exp_r := float(_active_move.get("aoe_radius", rad)) if (shape == "aoe" or (p_cnt == 1 and float(_active_move.get("aoe_radius", 0.0)) >= 3.2)) else 0.0
		var sub_d := dmg if p_cnt == 1 else maxf(dmg / float(p_cnt), dmg * 0.40)
		var base_dir := (facing_dir + Vector3(0.0, -0.40, 0.0)).normalized() if slot == "j_x" else facing_dir
		var span_deg := clampf(p_spread, 14.0, 48.0) if p_cnt >= 3 else clampf(p_spread, 10.0, 22.0)
		var awk_vfx_style := str(_active_move.get("vfx_style", ""))
		for i in p_cnt:
			var frac := 0.0 if p_cnt <= 1 else (float(i) / float(p_cnt - 1) - 0.5)
			var spread_deg := frac * span_deg
			var pdir := base_dir.rotated(Vector3.UP, deg_to_rad(spread_deg))
			var hit_r := clampf(rad * 0.42, 1.05, 1.85)
			_spawn_custom_projectile(pk, pdir, p_spd, hit_r, sub_d, kbh if p_cnt == 1 else maxf(kbh * 0.72, 10.0), kbv, stun, breaks_g, p_homing, causes_kd, 0.0, exp_r, awk_vfx_style)
		VfxHelper.spawn_burst(vfx_parent, global_position + Vector3(0.0, 1.0, 0.0) + facing_dir * 1.1, col, 0.60, maxf(rad, 2.8), 0.28)
		VfxHelper.spawn_shockwave_ring_exact(vfx_parent, global_position + Vector3(0.0, 0.9, 0.0) + facing_dir * 1.2, col, maxf(rad * 0.85, 2.4), 0.24)
		if is_ult or slot == "a_b":
			_trigger_awakened_cam_impact(col, is_ult, 0.78 if is_ult else 0.58, 5.8 if is_ult else 4.4)
		SfxHelper.play(vfx_parent, "ko" if is_ult else "special", -4.5, 1.15)
	elif shape == "line":
		var l_len := float(gm["length"])
		var l_wid := float(gm["half_width"])
		var orig := _get_attack_emit_transform().origin
		var vis_l := maxf(2.0, l_len - clampf((orig - global_position).dot(facing_dir), 0.0, l_len * 0.35))
		VfxHelper.spawn_energy_beam(vfx_parent, orig, facing_dir, vis_l, clampf(l_wid * 0.75, 0.58, 2.2), Color.WHITE, col, 0.46)
		VfxHelper.spawn_shockwave_ring_exact(vfx_parent, orig + facing_dir * 1.5, col, l_wid * 1.15, 0.28)
		_trigger_awakened_cam_impact(col, is_ult, 0.82 if is_ult else 0.64, 5.8 if is_ult else 4.8)
		SfxHelper.play(vfx_parent, "ko" if is_ult else "guard_break", -4.0, 1.15)
		_perform_line_pierce(l_len, l_wid, dmg, kbh, kbv, stun, col, breaks_g, causes_kd, opens_ch, freeze_t, c_bounce, b_vy)
	elif shape == "aoe" or slot in ["a_x", "j_x"] or rad >= 3.4:
		var a_rad := float(gm["eff_radius"])
		var aim_d := float(gm["aim_default"])
		var c_mode := str(gm.get("center_mode", "self"))
		var center := global_position if (c_mode == "self" or slot == "j_x" or aim_d <= 0.5) else (global_position + facing_dir * float(gm.get("center_offset", 2.2)) if c_mode == "front" else _get_locked_aim_point(aim_d))
		_spawn_awakened_aoe_vfx(center, a_rad, elem_id, col, is_ult, freeze_t)
		_trigger_awakened_cam_impact(col, is_ult, 0.84 if is_ult else 0.66, 6.0 if is_ult else 4.9)
		SfxHelper.play(vfx_parent, "ko" if is_ult else "hit_heavy", -4.0, 1.04)
		_perform_aoe_at(center, a_rad, dmg, kbh, kbv, stun, false, col, breaks_g, causes_kd, freeze_t, c_bounce, b_vy, opens_ch)
	else:
		VfxHelper.spawn_elemental_attack_vfx(vfx_parent, global_position + Vector3(0.0, 0.95, 0.0), facing_dir, elem_id, rad * 1.3, rad * 0.85, col, true, rad * 0.55, 16.0, 0.26)
		VfxHelper.spawn_shockwave_ring_exact(vfx_parent, global_position + Vector3(0.0, 0.16, 0.0) + facing_dir * (rad * 0.55), col, rad * 0.85, 0.28)
		_trigger_awakened_cam_impact(col, is_ult, 0.74 if is_ult else 0.58, 5.4 if is_ult else 4.5)
		SfxHelper.play(vfx_parent, "ko" if is_ult else "hit_heavy", -4.0, 1.08)
		_perform_melee_check(rad, dmg, kbh, kbv, stun, false, opens_ch, col, breaks_g, causes_kd, freeze_t, c_bounce, b_vy)
	return true
