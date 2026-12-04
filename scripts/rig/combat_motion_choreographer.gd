class_name CombatMotionChoreographer
extends RefCounted

# Full-body procedural combat & hit-reaction choreographer for 53-bone Skeleton3D + body_pivot.
# Zero per-frame Array/Dictionary allocations; all bone rest data and blend state are pre-cached.

const MOTION_LIBRARY_LOADER := preload("res://scripts/rig/motion_library_loader.gd")
const BASE_FIGHTER_REF_GLB_PATH := "res://assets/models/base_fighter.glb"
const MIXAMO_CAPOEIRA_GLB_PATH := "res://assets/models/animations/mixamo/mixamo_capoeira.glb"
const MIXAMO_ACTION_ADVENTURE_GLB_PATH := "res://assets/models/animations/mixamo/mixamo_action_adventure.glb"
const EXTERNAL_CC0_LIB_PATH := "res://assets/models/animations/emped_external_cc0_combat.tres"
const MIXAMO_AA_LOOP_CLIPS: PackedStringArray = [
	"idle", "idle_2", "idle_3", "idle_4", "idle_5",
	"walking", "running", "falling_idle",
	"crouched_sneaking_left", "crouched_sneaking_right",
	"left_cover_sneak", "right_cover_sneak",
]
const MIXAMO_CAPOEIRA_REACTION_CLIPS: PackedStringArray = [
	"macaco_side",
	"au",
	"au_to_role",
]

static var _shared_mixamo_aa_library: AnimationLibrary = null
static var _shared_mixamo_aa_checked: bool = false
static var _shared_external_cc0_library: AnimationLibrary = null
static var _shared_external_cc0_checked: bool = false
static var _shared_retargeted_aa_libs: Dictionary = {}
static var _shared_retargeted_cap_extra: Dictionary = {}

const MOTION_STYLES: PackedStringArray = [
	"jab_left",
	"cross_right",
	"body_hook_left",
	"uppercut_launch",
	"sky_upper_launch",
	"sky_kick_launch",
	"aqua_rising_launch",
	"savage_ground_slam",
	"bounce_axe_slam",
	"roundhouse_kick",
	"knee_strike",
	"low_sweep_kick",
	"spin_slash_360",
	"iaido_draw_slash",
	"sword_slash_right",
	"sword_slash_left",
	"overhead_slam",
	"rapid_flurry",
	"kunai_throw",
	"rasengan_charge",
	"beam_cast",
	"air_dive_kick",
	"dash_shoulder_ram",
	"grab_throw",
	"guard_counter",
	"mixamo_lead_jab",
	"mixamo_cross_punch",
	"mixamo_hook_punch",
	"mixamo_uppercut",
	"mixamo_roundhouse_kick",
	"mixamo_mma_kick",
	"mixamo_chapa_giratoria",
	"mixamo_flying_kick",
	"mixamo_mutant_swiping",
	"mixamo_elbow_punch",
	"mixamo_body_jab_cross",
	"mixamo_side_kick",
	"mixamo_spinning_back_kick",
	"mixamo_drop_kick",
	"mixamo_hurricane_kick",
	"mixamo_knee_jabs_uppercut",
	"mixamo_shoulder_throw",
	"mixamo_martelo_kick",
	"mixamo_chapa_kick",
	"mixamo_bencao_kick",
	"mixamo_armada_kick",
	"mixamo_meia_lua",
	"mocap_tkd_jump_spin_kick",
	"mocap_tkd_spin_combo",
	"mocap_accad_axe_kick",
	"mocap_accad_body_hook",
	"mocap_m2m_ground_pound",
]

const PROCEDURAL_SIGNATURE_STYLES: PackedStringArray = [
	"sky_upper_launch",
	"sky_kick_launch",
	"aqua_rising_launch",
	"savage_ground_slam",
	"bounce_axe_slam",
	"knee_strike",
	"low_sweep_kick",
	"body_hook_left",
]

const HIT_KINDS: PackedStringArray = [
	"light",
	"body_crumple",
	"low_stagger",
	"air_hit",
	"heavy",
	"kneel",
	"launch",
	"knockback",
	"downed",
	"wall_splat",
	"ground_bounce",
	"screw_spin",
	"screw_slide",
	"escape_backflip",
	"escape_tech_stand",
	"hit_light_l",
	"hit_light_r",
	"hit_body_l",
	"hit_body_r",
	"hit_heavy_head",
	"hit_back",
	"hit_side_heavy",
	"hit_guard_block",
	"hit_guard_break",
	"hit_crumple",
	"hit_kneel",
	"hit_low_trip",
	"hit_launch",
	"hit_air_juggle",
	"hit_knockback",
	"hit_wall_splat",
	"hit_bounce",
	"hit_downed_otg",
	"getup",
]

const SWORD_ARCHETYPES: PackedStringArray = ["sword", "dual_sword", "heavy"]
const _CLIPS_HIT_LIGHT: PackedStringArray = ["Hit_Chest", "Hit_Head", "kk/Hit_A"]
const _CLIPS_HIT_HEAVY: PackedStringArray = ["Hit_Chest", "Hit_Head", "kk/Hit_A"]
const _CLIPS_HIT_KNEEL: PackedStringArray = ["Idle", "Hit_Chest"]
# Never play Death01 under procedural out_body_rot.x=-1.42 (double-lays character straight through the floor!)
const _CLIPS_HIT_DOWNED: PackedStringArray = ["Idle", "Hit_Head"]
const _CLIPS_JUMP_HIT: PackedStringArray = ["ual2/Hit_Knockback", "kk/Hit_B", "Jump", "Hit_Head"]
const _CLIPS_IDLE_HIT: PackedStringArray = ["Hit_Chest", "Hit_Head", "kk/Hit_A", "Idle"]
# Elite 6 signature melee clip pools (forward-facing, zero 90-110 deg sideways hips drift!)
const _CLIPS_LEESIN_PALM: PackedStringArray = ["cmu/martial_punch_strike", "cmu/karate_lunge_punch", "kk/Melee_Unarmed_Attack_Punch_A"]
const _CLIPS_LEESIN_KICK: PackedStringArray = ["kk/Melee_Unarmed_Attack_Kick", "cmu/brawler_heavy_kick", "cmu/karate_front_kick"]
const _CLIPS_LEESIN_HEAVY_KICK: PackedStringArray = ["cmu/brawler_heavy_kick", "cmu/karate_front_kick", "kk/Melee_Unarmed_Attack_Kick"]
const _CLIPS_LEESIN_FLURRY: PackedStringArray = ["cmu/combo_punch_and_kick", "cmu/karate_heian_combo", "kk/Melee_Unarmed_Attack_Kick"]
const _CLIPS_SHANKS_A: PackedStringArray = ["ual2/Sword_Regular_A", "ual2/Sword_Regular_B", "ual2/Sword_Regular_C", "Sword_Attack"]
const _CLIPS_SHANKS_B: PackedStringArray = ["ual2/Sword_Regular_B", "ual2/Sword_Regular_C", "ual2/Sword_Regular_A", "Sword_Attack"]
const _CLIPS_SHANKS_C: PackedStringArray = ["ual2/Sword_Regular_C", "ual2/Sword_Heavy_Combo", "ual2/Sword_Regular_A", "Sword_Attack"]
const _CLIPS_SHANKS_DASH: PackedStringArray = ["ual2/Sword_Dash", "ual2/Sword_Regular_C", "ual2/Sword_Regular_A", "Sword_Attack"]
const _CLIPS_LUFFY_PUNCH: PackedStringArray = ["cmu/karate_lunge_punch", "kk/Melee_Unarmed_Attack_Punch_A", "cmu/martial_punch_strike", "Punch_Cross"]
const _CLIPS_LUFFY_FLURRY: PackedStringArray = ["cmu/boxing_combo_a", "cmu/martial_punch_strike", "cmu/boxing_jab_cross", "kk/Melee_Unarmed_Attack_Punch_A"]
const _CLIPS_PUNCH_JAB: PackedStringArray = ["cmu/boxing_jab_cross", "cmu/karate_lunge_punch", "kk/Melee_Unarmed_Attack_Punch_A", "Punch_Jab", "ual2/Melee_Hook", "Idle"]
const _CLIPS_PUNCH_CROSS: PackedStringArray = ["cmu/martial_punch_strike", "cmu/boxing_combo_a", "kk/Melee_Unarmed_Attack_Punch_A", "ual2/Melee_Hook", "Punch_Cross", "Idle"]
const _CLIPS_PUNCH_UPPER: PackedStringArray = ["cmu/boxing_hook_upper", "cmu/karate_elbow_combo", "kk/Melee_Unarmed_Attack_Punch_A", "Punch_Cross", "Idle"]
const _CLIPS_PUNCH_FLURRY: PackedStringArray = ["cmu/punch_heavy_combo", "cmu/boxing_sparring_a", "cmu/punch_left_combo", "kk/Melee_Unarmed_Attack_Punch_A", "Punch_Jab", "Idle"]
const _CLIPS_PUNCH_SLAM: PackedStringArray = ["cmu/punch_heavy_combo", "kk/Melee_1H_Attack_Jump_Chop", "kk/Melee_Unarmed_Attack_Punch_A", "Punch_Cross", "Idle"]
const _CLIPS_PUNCH_KNIFEHAND: PackedStringArray = ["cmu/karate_knifehand_strike", "cmu/boxing_combo_b", "kk/Melee_Unarmed_Attack_Punch_A", "ual2/Melee_Hook", "Idle"]
const _CLIPS_KICK_ROUNDHOUSE: PackedStringArray = ["cmu/karate_roundhouse_kick", "cmu/karate_front_kick", "cmu/karate_side_kick", "kk/Melee_Unarmed_Attack_Kick", "ual2/NinjaJump_Idle", "Jump", "Idle"]
const _CLIPS_KICK_FRONT: PackedStringArray = ["cmu/karate_front_kick", "cmu/kick_front_right", "cmu/karate_roundhouse_kick", "kk/Melee_Unarmed_Attack_Kick", "ual2/NinjaJump_Idle", "Idle"]
const _CLIPS_KICK_DIVE: PackedStringArray = ["cmu/karate_side_kick", "cmu/karate_roundhouse_kick", "cmu/karate_front_kick", "kk/Melee_Unarmed_Attack_Kick", "ual2/NinjaJump_Idle", "Jump", "Idle"]
const _CLIPS_DASH_SHOULDER: PackedStringArray = ["cmu/karate_lunge_punch", "kk/Dodge_Forward", "kk/Melee_Unarmed_Attack_Punch_A", "ual2/Melee_Hook", "Idle"]
const _CLIPS_GRAB_THROW: PackedStringArray = ["kk/Throw", "ual2/OverhandThrow", "kk/PickUp", "Punch_Cross", "Idle"]
const _CLIPS_UNARMED_THROW: PackedStringArray = ["kk/Throw", "kk/Ranged_Magic_Shoot", "ual2/OverhandThrow", "Spell_Simple_Shoot", "Punch_Cross"]
const _CLIPS_MAGIC_BEAM: PackedStringArray = ["kk/Ranged_Magic_Shoot", "kk/Ranged_Magic_Spellcasting", "kk/Ranged_Magic_Summon", "Spell_Simple_Shoot", "Idle"]
const _CLIPS_MAGIC_CHARGE: PackedStringArray = ["kk/Ranged_Magic_Spellcasting", "kk/Ranged_Magic_Summon", "kk/Ranged_Magic_Raise", "Spell_Simple_Shoot", "Idle"]
const _CLIPS_AWAKENING_TAUNT: PackedStringArray = ["kk/Skeletons_Taunt", "kk/Skeletons_Awaken_Standing", "kk/Ranged_Magic_Summon", "Idle"]
const _CLIPS_GUARD_COUNTER: PackedStringArray = ["kk/Melee_Block_Attack", "cmu/karate_knifehand_strike", "cmu/karate_low_block", "ual2/Sword_Block", "Idle"]
const _CLIPS_DODGE_FWD: PackedStringArray = ["kk/Dodge_Forward", "cmu/acro_dive_roll", "Roll", "Idle"]
const _CLIPS_DODGE_BACK: PackedStringArray = ["kk/Dodge_Backward", "kk/Dodge_Left", "Roll", "Idle"]
const _CLIPS_DODGE_LEFT: PackedStringArray = ["kk/Dodge_Left", "kk/Dodge_Forward", "Roll", "Idle"]
const _CLIPS_DODGE_RIGHT: PackedStringArray = ["kk/Dodge_Right", "kk/Dodge_Forward", "Roll", "Idle"]
const _CLIPS_JUMP_IDLE: PackedStringArray = ["kk/Jump_Idle", "ual2/NinjaJump_Idle", "Jump", "Idle"]
const _CLIPS_SWORD_A: PackedStringArray = ["kk/Melee_1H_Attack_Slice_Diagonal", "ual2/Sword_Regular_A", "Sword_Attack", "Sword_Idle"]
const _CLIPS_SWORD_B: PackedStringArray = ["kk/Melee_1H_Attack_Slice_Horizontal", "cmu/swordplay_slash_a", "ual2/Sword_Regular_B", "Sword_Attack", "Sword_Idle"]
const _CLIPS_SWORD_C: PackedStringArray = ["kk/Melee_1H_Attack_Stab", "cmu/swordplay_slash_b", "ual2/Sword_Regular_C", "Sword_Attack", "Sword_Idle"]
const _CLIPS_SWORD_IAIDO: PackedStringArray = ["cmu/swordplay_slash_c", "kk/Melee_1H_Attack_Slice_Diagonal", "ual2/Sword_Regular_C", "Sword_Attack"]
const _CLIPS_SWORD_HEAVY: PackedStringArray = ["kk/Melee_1H_Attack_Jump_Chop", "kk/Melee_1H_Attack_Chop", "ual2/Sword_Heavy_Combo", "ual2/Sword_Regular_C", "Sword_Attack"]
const _CLIPS_SWORD_DASH: PackedStringArray = ["kk/Melee_1H_Attack_Stab", "ual2/Sword_Dash", "ual2/Sword_Regular_C", "Sword_Attack"]
const _CLIPS_SWORD_SPIN: PackedStringArray = ["kk/Melee_2H_Attack_Spin", "cmu/acro_pirouette_spin", "ual2/Sword_Regular_C", "Sword_Attack"]
const _CLIPS_DUAL_A: PackedStringArray = ["kk/Melee_Dualwield_Attack_Slice", "ual2/Sword_Regular_A", "Sword_Attack"]
const _CLIPS_DUAL_B: PackedStringArray = ["kk/Melee_Dualwield_Attack_Chop", "ual2/Sword_Regular_B", "Sword_Attack"]
const _CLIPS_DUAL_C: PackedStringArray = ["kk/Melee_Dualwield_Attack_Stab", "ual2/Sword_Regular_C", "Sword_Attack"]
const _CLIPS_DUAL_SPIN: PackedStringArray = ["kk/Melee_2H_Attack_Spinning", "kk/Melee_Dualwield_Attack_Slice", "ual2/Sword_Regular_C", "Sword_Attack"]
const _CLIPS_HEAVY_CHOP: PackedStringArray = ["kk/Melee_2H_Attack_Chop", "kk/Melee_2H_Attack_Slice", "ual2/Sword_Heavy_Combo", "Sword_Attack"]
const _CLIPS_HEAVY_SLICE: PackedStringArray = ["kk/Melee_2H_Attack_Slice", "kk/Melee_2H_Attack_Stab", "ual2/Sword_Heavy_Combo", "Sword_Attack"]
const _CLIPS_HEAVY_SPIN: PackedStringArray = ["kk/Melee_2H_Attack_Spin", "kk/Melee_2H_Attack_Spinning", "kk/Melee_2H_Attack_Chop", "ual2/Sword_Regular_C"]
const _CLIPS_HEAVY_STAB: PackedStringArray = ["kk/Melee_2H_Attack_Stab", "kk/Melee_2H_Attack_Chop", "ual2/Sword_Dash", "Sword_Attack"]
const _CLIPS_SWORD_IDLE: PackedStringArray = ["kk/Melee_2H_Idle", "Sword_Idle", "Idle"]
const _CLIPS_IDLE_ONLY: PackedStringArray = ["kk/Idle_A", "Idle"]

# Mixamo real-mocap clip candidate pools (0% procedural bone override when active)
const _CLIPS_MIXAMO_LEAD_JAB: PackedStringArray = ["mixamo/Lead_Jab", "Punch_Jab", "Idle"]
const _CLIPS_MIXAMO_CROSS_PUNCH: PackedStringArray = ["mixamo/Cross_Punch", "Punch_Cross", "Idle"]
const _CLIPS_MIXAMO_HOOK_PUNCH: PackedStringArray = ["mixamo/Hook_Punch", "ual2/Melee_Hook", "Punch_Cross", "Idle"]
const _CLIPS_MIXAMO_UPPERCUT: PackedStringArray = ["mixamo/Uppercut", "Punch_Cross", "Idle"]
const _CLIPS_MIXAMO_ROUNDHOUSE_KICK: PackedStringArray = ["mixamo/Roundhouse_Kick", "cmu/karate_roundhouse_kick", "Idle"]
const _CLIPS_MIXAMO_MMA_KICK: PackedStringArray = ["mixamo/Mma_Kick", "cmu/karate_front_kick", "Idle"]
const _CLIPS_MIXAMO_CHAPA_GIRATORIA: PackedStringArray = ["mixamo/Chapa_Giratoria_2", "cmu/karate_roundhouse_kick", "Idle"]
const _CLIPS_MIXAMO_FLYING_KICK: PackedStringArray = ["mixamo/Flying_Kick", "cmu/karate_side_kick", "Idle"]
const _CLIPS_MIXAMO_MUTANT_SWIPING: PackedStringArray = ["mixamo/Mutant_Swiping", "ual2/Melee_Hook", "Idle"]
const _CLIPS_MIXAMO_ELBOW_PUNCH: PackedStringArray = ["mixamo/Elbow_Punch", "mixamo/Cross_Punch", "Idle"]
const _CLIPS_MIXAMO_BODY_JAB_CROSS: PackedStringArray = ["mixamo/Body_Jab_Cross", "mixamo/Cross_Punch", "Idle"]
const _CLIPS_MIXAMO_SIDE_KICK: PackedStringArray = ["mixamo/Side_Kick", "mixamo/Roundhouse_Kick", "Idle"]
const _CLIPS_MIXAMO_SPINNING_BACK_KICK: PackedStringArray = ["mixamo/Kicking", "mixamo/Chapa_Giratoria_2", "Idle"]
const _CLIPS_MIXAMO_DROP_KICK: PackedStringArray = ["mixamo/Drop_Kick", "mixamo/Flying_Kick", "Idle"]
const _CLIPS_MIXAMO_HURRICANE_KICK: PackedStringArray = ["mixamo/Hurricane_Kick", "mixamo/Flying_Kick", "Idle"]
const _CLIPS_MIXAMO_KNEE_JABS_UPPERCUT: PackedStringArray = ["mixamo/Knee_Jabs_To_Uppercut", "mixamo/Uppercut", "Idle"]
const _CLIPS_MIXAMO_SHOULDER_THROW: PackedStringArray = ["mixamo/Shoulder_Throw_Aggressor", "ual2/OverhandThrow", "Idle"]
const _CLIPS_MIXAMO_MARTELO_KICK: PackedStringArray = ["mixamo_capoeira/martelo_2", "mixamo/Roundhouse_Kick", "Idle"]
const _CLIPS_MIXAMO_CHAPA_KICK: PackedStringArray = ["mixamo_capoeira/chapa_2", "mixamo/Mma_Kick", "Idle"]
const _CLIPS_MIXAMO_BENCAO_KICK: PackedStringArray = ["mixamo_capoeira/bencao", "mixamo/Mma_Kick", "Idle"]
const _CLIPS_MIXAMO_ARMADA_KICK: PackedStringArray = ["mixamo_capoeira/armada", "mixamo/Chapa_Giratoria_2", "Idle"]
const _CLIPS_MIXAMO_MEIA_LUA: PackedStringArray = ["mixamo_capoeira/meia_lua_de_compasso", "mixamo/Chapa_Giratoria_2", "Idle"]
const _CLIPS_MOCAP_TKD_JUMP_SPIN_KICK: PackedStringArray = ["cmu/tkd_jump_spin_kick", "mixamo/Hurricane_Kick", "Idle"]
const _CLIPS_MOCAP_TKD_SPIN_COMBO: PackedStringArray = ["cmu/tkd_spin_kick_combo", "mixamo/Kicking", "Idle"]
const _CLIPS_MOCAP_ACCAD_AXE_KICK: PackedStringArray = ["ext/accad_axe_kick", "mixamo_capoeira/chapa_2", "Idle"]
const _CLIPS_MOCAP_ACCAD_BODY_HOOK: PackedStringArray = ["ext/accad_body_hook_left", "mixamo/Body_Jab_Cross", "Idle"]
const _CLIPS_MOCAP_M2M_GROUND_POUND: PackedStringArray = ["ext/m2m_attack_ground_pound", "mixamo/Mutant_Swiping", "Idle"]
const _CLIPS_MIXAMO_GUARD: PackedStringArray = ["mixamo/Center_Block", "mixamo/Standing_Block_Idle", "ual2/Sword_Block", "Crouch_Idle", "Idle"]
const _CLIPS_MIXAMO_GUARD_IDLE: PackedStringArray = ["mixamo/Standing_Block_Idle", "mixamo/Center_Block", "ual2/Sword_Block", "Idle"]
const _CLIPS_MIXAMO_GUARD_BLOCK_REACT: PackedStringArray = ["mixamo/Standing_Block_React_Large", "mixamo/Center_Block", "ual2/Sword_Block"]
const _CLIPS_MIXAMO_GUARD_BREAK_START: PackedStringArray = ["mixamo/Stunned", "mixamo/Dizzy_Idle", "Hit_Head"]
const _CLIPS_MIXAMO_GUARD_BREAK_LOOP: PackedStringArray = ["mixamo/Dizzy_Idle", "mixamo/Stunned", "Hit_Head"]
const _CLIPS_MIXAMO_HIT_HEAD: PackedStringArray = ["mixamo/Head_Hit", "mixamo/Standing_React_Small_From_Front", "Hit_Head", "Hit_Chest"]
const _CLIPS_MIXAMO_HIT_LIGHT_FRONT: PackedStringArray = ["mixamo/Standing_React_Small_From_Front", "mixamo/Head_Hit", "Hit_Head"]
const _CLIPS_MIXAMO_HIT_LIGHT_SIDE: PackedStringArray = ["mixamo/Hit_On_Side_Of_Head", "mixamo/Head_Hit", "Hit_Head"]
const _CLIPS_MIXAMO_HIT_HEAVY_HEAD: PackedStringArray = ["mixamo/Big_Hit_To_Head", "mixamo/Head_Hit", "Hit_Head"]
const _CLIPS_MIXAMO_HIT_BODY: PackedStringArray = ["mixamo/Hit_To_Body", "mixamo/Hit_On_Side_Of_Body", "mixamo/Rib_Hit", "mixamo/Stomach_Hit", "Hit_Chest"]
const _CLIPS_MIXAMO_HIT_BODY_LEFT: PackedStringArray = ["mixamo/Hit_On_Side_Of_Body", "mixamo/Hit_To_Body", "mixamo/Stomach_Hit", "Hit_Chest"]
const _CLIPS_MIXAMO_HIT_BODY_RIGHT: PackedStringArray = ["mixamo/Rib_Hit", "mixamo/Stomach_Hit", "mixamo/Hit_To_Body", "Hit_Chest"]
const _CLIPS_MIXAMO_HIT_BACK_HEAVY: PackedStringArray = ["mixamo/Standing_React_Large_From_Back", "mixamo/Hit_On_Back_Of_Head", "Hit_Chest"]
const _CLIPS_MIXAMO_HIT_BACK_LIGHT: PackedStringArray = ["mixamo/Hit_On_Back_Of_Head", "mixamo/Standing_React_Large_From_Back", "Hit_Head"]
const _CLIPS_MIXAMO_HIT_SIDE_LEFT: PackedStringArray = ["mixamo/Standing_React_Large_From_Left", "mixamo/Hit_On_Side_Of_Body", "Hit_Chest"]
const _CLIPS_MIXAMO_HIT_SIDE_RIGHT: PackedStringArray = ["mixamo/Standing_React_Large_From_Right", "mixamo/Rib_Hit", "Hit_Chest"]
const _CLIPS_MIXAMO_HIT_STOMACH: PackedStringArray = ["mixamo/Stomach_Hit", "mixamo/Kidney_Hit", "mixamo/Hit_To_Body", "Hit_Chest"]
const _CLIPS_MIXAMO_HIT_CRUMPLE: PackedStringArray = ["mixamo/Kidney_Hit", "mixamo/Stomach_Hit", "mixamo/Hit_To_Body", "Hit_Chest"]
const _CLIPS_MIXAMO_HIT_CRUMPLE_ALT: PackedStringArray = ["mixamo/Stomach_Hit", "mixamo/Kidney_Hit", "mixamo/Hit_To_Body", "Hit_Chest"]
const _CLIPS_MIXAMO_HIT_KNEEL: PackedStringArray = ["mixamo/Dying", "mixamo/Hit_To_Body", "Idle"]
const _CLIPS_MIXAMO_HIT_LOW_TRIP: PackedStringArray = ["mixamo/Tripping", "mixamo/Sweep_Fall", "Hit_Chest"]
const _CLIPS_MIXAMO_HIT_KNOCKBACK: PackedStringArray = ["mixamo/Flying_Back_Death", "mixamo/Shoulder_Hit_And_Fall", "mixamo/Knocked_Down"]
const _CLIPS_MIXAMO_HIT_KNOCKBACK_ALT: PackedStringArray = ["mixamo/Shoulder_Hit_And_Fall", "mixamo/Flying_Back_Death", "mixamo/Knocked_Down"]
const _CLIPS_MIXAMO_HIT_LAUNCH: PackedStringArray = ["mixamo/Receive_Uppercut_To_The_Face", "mixamo_action_adventure/falling_idle", "Jump"]
const _CLIPS_MIXAMO_HIT_AIR: PackedStringArray = ["mixamo/Flying_Back_Death", "mixamo_action_adventure/falling_idle", "Jump"]
const _CLIPS_MIXAMO_HIT_BOUNCE: PackedStringArray = ["mixamo/Fall_Flat", "mixamo/Sweep_Fall", "mixamo_action_adventure/hard_landing"]
const _CLIPS_MIXAMO_HIT_BOUNCE_RISE: PackedStringArray = ["mixamo/Sweep_Fall", "mixamo_action_adventure/falling_idle", "mixamo/Fall_Flat"]
const _CLIPS_MIXAMO_HIT_DOWNED_OTG: PackedStringArray = ["mixamo/Fall_Flat", "mixamo/Knocked_Down", "Idle"]
const _CLIPS_MIXAMO_HIT_WALL: PackedStringArray = ["mixamo/Standing_React_Large_From_Front", "mixamo/Hit_To_Body", "mixamo/Head_Hit"]
const _CLIPS_MIXAMO_HIT_SCREW_SPIN: PackedStringArray = ["mixamo_capoeira/au_to_role", "mixamo_capoeira/chapa_giratoria_2", "mixamo_action_adventure/falling_idle"]
const _CLIPS_MIXAMO_ESCAPE_BACKFLIP: PackedStringArray = ["mixamo_capoeira/macaco_side", "mixamo_capoeira/au", "mixamo/Kip_Up"]
const _CLIPS_MIXAMO_ESCAPE_TECH_STAND: PackedStringArray = ["mixamo/Kip_Up", "mixamo_action_adventure/falling_to_roll", "mixamo/Getting_Up"]
const _CLIPS_MIXAMO_DOWNED: PackedStringArray = ["mixamo/Knocked_Down", "mixamo/Falling_Back_Death", "Idle"]
const _CLIPS_MIXAMO_DOWNED_ALT: PackedStringArray = ["mixamo/Falling_Back_Death", "mixamo/Knocked_Down", "Idle"]
const _CLIPS_MIXAMO_GETUP: PackedStringArray = ["mixamo/Getting_Up", "mixamo/Kip_Up", "ual2/LayToIdle", "Idle"]
const _CLIPS_MIXAMO_KIP_UP: PackedStringArray = ["mixamo/Kip_Up", "mixamo_action_adventure/falling_to_roll", "mixamo/Getting_Up", "Idle"]
const _CLIPS_MIXAMO_DODGE_BACK: PackedStringArray = ["mixamo/Dodging_Back", "mixamo_action_adventure/falling_to_roll", "Roll"]

# Mixamo Core + Action Adventure Pack real-mocap combat stance, locomotion, jump, fall, land & roll pools
const _CLIPS_MIXAMO_IDLE: PackedStringArray = ["mixamo/Fighting_Idle", "mixamo_action_adventure/idle_2", "mixamo_action_adventure/idle", "Idle"]
const _CLIPS_MIXAMO_IDLE_AGILE: PackedStringArray = ["mixamo/Bouncing_Fight_Idle", "mixamo/Fighting_Idle", "mixamo_action_adventure/idle_2", "Idle"]
const _CLIPS_MIXAMO_WALK: PackedStringArray = ["mixamo_action_adventure/walking", "mixamo_action_adventure/running", "Walk", "Run"]
const _CLIPS_MIXAMO_RUN: PackedStringArray = ["mixamo_action_adventure/running", "mixamo_action_adventure/walking", "Run"]
const _CLIPS_MIXAMO_SPRINT: PackedStringArray = ["mixamo_action_adventure/running", "Sprint", "Run"]
const _CLIPS_MIXAMO_BRAKE: PackedStringArray = ["mixamo_action_adventure/run_to_stop", "mixamo_action_adventure/hard_landing", "Run"]
const _CLIPS_MIXAMO_JUMP_START: PackedStringArray = ["mixamo_action_adventure/jumping_up", "mixamo_action_adventure/falling_idle", "Jump_Start", "Jump"]
const _CLIPS_MIXAMO_FALL_AIR: PackedStringArray = ["mixamo_action_adventure/falling_idle", "Jump_Idle", "Jump"]
const _CLIPS_MIXAMO_LAND: PackedStringArray = ["mixamo_action_adventure/hard_landing", "mixamo/Fighting_Idle", "Jump_Land", "Idle"]
const _CLIPS_MIXAMO_ROLL: PackedStringArray = ["mixamo_action_adventure/falling_to_roll", "mixamo/Kip_Up", "mixamo/Getting_Up", "Roll"]

enum BoneSlot {
	HIPS = 0,
	SPINE1,
	SPINE2,
	SPINE3,
	NECK,
	HEAD,
	SHOULDER_L,
	UARM_L,
	FARM_L,
	HAND_L,
	SHOULDER_R,
	UARM_R,
	FARM_R,
	HAND_R,
	THIGH_L,
	SHIN_L,
	FOOT_L,
	THIGH_R,
	SHIN_R,
	FOOT_R,
	COUNT,
}

const BONE_CANDIDATES := [
	["DEF-hips", "Hips", "J_Bip_C_Hips", "mixamorig:Hips", "hips"],
	["DEF-spine.001", "Spine", "J_Bip_C_Spine", "mixamorig:Spine", "spine.001"],
	["DEF-spine.002", "Chest", "J_Bip_C_Chest", "mixamorig:Spine1", "spine.002"],
	["DEF-spine.003", "UpperChest", "J_Bip_C_UpperChest", "mixamorig:Spine2", "spine.003"],
	["DEF-neck", "Neck", "J_Bip_C_Neck", "mixamorig:Neck", "neck"],
	["DEF-head", "Head", "J_Bip_C_Head", "mixamorig:Head", "head"],
	["DEF-shoulder.L", "LeftShoulder", "J_Bip_L_Shoulder", "mixamorig:LeftShoulder", "shoulder.L"],
	["DEF-upper_arm.L", "LeftUpperArm", "J_Bip_L_UpperArm", "mixamorig:LeftArm", "upper_arm.L"],
	["DEF-forearm.L", "LeftLowerArm", "J_Bip_L_LowerArm", "mixamorig:LeftForeArm", "forearm.L"],
	["DEF-hand.L", "LeftHand", "J_Bip_L_Hand", "mixamorig:LeftHand", "hand.L"],
	["DEF-shoulder.R", "RightShoulder", "J_Bip_R_Shoulder", "mixamorig:RightShoulder", "shoulder.R"],
	["DEF-upper_arm.R", "RightUpperArm", "J_Bip_R_UpperArm", "mixamorig:RightArm", "upper_arm.R"],
	["DEF-forearm.R", "RightLowerArm", "J_Bip_R_LowerArm", "mixamorig:RightForeArm", "forearm.R"],
	["DEF-hand.R", "RightHand", "J_Bip_R_Hand", "mixamorig:RightHand", "hand.R"],
	["DEF-thigh.L", "LeftUpperLeg", "J_Bip_L_UpperLeg", "mixamorig:LeftUpLeg", "thigh.L"],
	["DEF-shin.L", "LeftLowerLeg", "J_Bip_L_LowerLeg", "mixamorig:LeftLeg", "shin.L"],
	["DEF-foot.L", "LeftFoot", "J_Bip_L_Foot", "mixamorig:LeftFoot", "foot.L"],
	["DEF-thigh.R", "RightUpperLeg", "J_Bip_R_UpperLeg", "mixamorig:RightUpLeg", "thigh.R"],
	["DEF-shin.R", "RightLowerLeg", "J_Bip_R_LowerLeg", "mixamorig:RightLeg", "shin.R"],
	["DEF-foot.R", "RightFoot", "J_Bip_R_Foot", "mixamorig:RightFoot", "foot.R"],
]

var _skeleton: Skeleton3D = null
var _bone_idx: PackedInt32Array = PackedInt32Array()
var _parent_rest_g: Array[Quaternion] = []
var _parent_rest_g_inv: Array[Quaternion] = []
var _local_rest_rot: Array[Quaternion] = []
var _local_rest_pos: Array[Vector3] = []
var _tgt_hips_y_offset: float = 0.0
var _cur_hips_y_offset: float = 0.0
var _hips_pos_dirty: bool = false

# Output body_pivot targets computed in-place (zero allocation)
var out_body_pos: Vector3 = Vector3.ZERO
var out_body_rot: Vector3 = Vector3.ZERO
var out_body_scale: Vector3 = Vector3.ONE
var out_blend_speed: float = 20.0
var out_instant_snap: bool = false
var out_wrap_yaw_on_entry: bool = false
# Wave 27 ground-contact leg modes (0=none, 1=plant foot, 2=kneel knee on floor, 3=foot at height) + contact-fit lunge weight.
const LEG_NONE := 0
const LEG_PLANT := 1
const LEG_KNEEL := 2
const LEG_HEIGHT := 3
var out_leg_ik_l: int = 0
var out_leg_ik_r: int = 0
var out_leg_ik_h_l: float = 0.0
var out_leg_ik_h_r: float = 0.0
var out_leg_ik_w: float = 0.0
var out_contact_fit: float = 0.0
var out_contact_fit_max: float = 0.6

# Smoothly interpolated bone target Eulers in character model space (+X=Left, +Y=Up, +Z=Forward)
var _cur_hips := Vector3.ZERO
var _cur_spine := Vector3.ZERO
var _cur_head := Vector3.ZERO
var _cur_sh_l := Vector3.ZERO
var _cur_ua_l := Vector3.ZERO
var _cur_fa_l := Vector3.ZERO
var _cur_hand_l := Vector3.ZERO
var _cur_sh_r := Vector3.ZERO
var _cur_ua_r := Vector3.ZERO
var _cur_fa_r := Vector3.ZERO
var _cur_hand_r := Vector3.ZERO
var _cur_th_l := Vector3.ZERO
var _cur_sn_l := Vector3.ZERO
var _cur_ft_l := Vector3.ZERO
var _cur_th_r := Vector3.ZERO
var _cur_sn_r := Vector3.ZERO
var _cur_ft_r := Vector3.ZERO

var _w_hips: float = 0.0
var _w_spine: float = 0.0
var _w_head: float = 0.0
var _w_arm_l: float = 0.0
var _w_arm_r: float = 0.0
var _w_leg_l: float = 0.0
var _w_leg_r: float = 0.0

# Frame targets reset before each evaluation
var _tgt_hips := Vector3.ZERO
var _tgt_spine := Vector3.ZERO
var _tgt_head := Vector3.ZERO
var _tgt_sh_l := Vector3.ZERO
var _tgt_ua_l := Vector3.ZERO
var _tgt_fa_l := Vector3.ZERO
var _tgt_hand_l := Vector3.ZERO
var _tgt_sh_r := Vector3.ZERO
var _tgt_ua_r := Vector3.ZERO
var _tgt_fa_r := Vector3.ZERO
var _tgt_hand_r := Vector3.ZERO
var _tgt_th_l := Vector3.ZERO
var _tgt_sn_l := Vector3.ZERO
var _tgt_ft_l := Vector3.ZERO
var _tgt_th_r := Vector3.ZERO
var _tgt_sn_r := Vector3.ZERO
var _tgt_ft_r := Vector3.ZERO

var _tw_hips: float = 0.0
var _tw_spine: float = 0.0
var _tw_head: float = 0.0
var _tw_arm_l: float = 0.0
var _tw_arm_r: float = 0.0
var _tw_leg_l: float = 0.0
var _tw_leg_r: float = 0.0

var _was_active_spin: bool = false
var _last_attack_id: String = ""
var limb_weight_mult: float = 1.0
var stance_profile: String = ""
var body_morph_profile: String = ""
var active_contact_limb: String = ""
var active_hit_zone: String = ""
var last_used_mocap_clip: bool = false
var last_used_mixamo_clip: bool = false
var _acc_head_attach: Node3D = null
var _last_attack_style: String = ""
var _last_phase: String = ""
var _hit_snap_pending: bool = false
var _snap_idle_next: bool = false
var _hit_alt_sign: float = 1.0
var _anim_player: AnimationPlayer = null
var _last_mixamo_clip: String = ""
var _mixamo_clip_elapsed: float = 0.0
var active_hit_variant: String = ""
var active_hit_seq: int = 0
var active_guard_recoil: float = 0.0
var active_vel_y: float = 0.0
var active_is_heavy_hit: bool = false
var active_hit_dir_local: Vector3 = Vector3.BACK
var active_hit_prog_hint: float = 0.0
var _last_eval_hit_seq: int = -1

func _init() -> void:
	_bone_idx.resize(BoneSlot.COUNT)
	_parent_rest_g.resize(BoneSlot.COUNT)
	_parent_rest_g_inv.resize(BoneSlot.COUNT)
	_local_rest_rot.resize(BoneSlot.COUNT)
	_local_rest_pos.resize(BoneSlot.COUNT)
	for i in BoneSlot.COUNT:
		_bone_idx[i] = -1
		_parent_rest_g[i] = Quaternion.IDENTITY
		_parent_rest_g_inv[i] = Quaternion.IDENTITY
		_local_rest_rot[i] = Quaternion.IDENTITY
		_local_rest_pos[i] = Vector3.ZERO

func _find_anim_player_in_tree(node: Node) -> AnimationPlayer:
	if node == null or not is_instance_valid(node) or node.is_queued_for_deletion():
		return null
	if node is AnimationPlayer:
		return node as AnimationPlayer
	for ch in node.get_children():
		var found: AnimationPlayer = _find_anim_player_in_tree(ch)
		if found != null:
			return found
	return null

func _resolve_bound_anim_player(skel: Skeleton3D) -> AnimationPlayer:
	if skel == null:
		return null
	var cur: Node = skel
	for _depth in 4:
		var par: Node = cur.get_parent()
		if par == null:
			break
		var ap: AnimationPlayer = _find_anim_player_in_tree(par)
		if ap != null:
			return ap
		cur = par
	return null

static func get_or_load_mixamo_action_adventure_library() -> AnimationLibrary:
	if _shared_mixamo_aa_checked:
		return _shared_mixamo_aa_library
	_shared_mixamo_aa_checked = true
	if not ResourceLoader.exists(MIXAMO_ACTION_ADVENTURE_GLB_PATH):
		return null
	var scene := ResourceLoader.load(MIXAMO_ACTION_ADVENTURE_GLB_PATH) as PackedScene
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
	if src_ap != null:
		var lib := AnimationLibrary.new()
		for aname in src_ap.get_animation_list():
			var orig: Animation = src_ap.get_animation(aname)
			if orig != null:
				if aname in MIXAMO_AA_LOOP_CLIPS:
					orig.loop_mode = Animation.LOOP_LINEAR
				lib.add_animation(aname, orig)
		_shared_mixamo_aa_library = lib
	inst.free()
	return _shared_mixamo_aa_library

static func attach_mixamo_action_adventure(ap: AnimationPlayer) -> void:
	if ap == null or not is_instance_valid(ap):
		return
	if ap.has_animation_library("mixamo_action_adventure"):
		return
	var aa_lib := get_or_load_mixamo_action_adventure_library()
	if aa_lib != null:
		ap.add_animation_library("mixamo_action_adventure", aa_lib)

static func get_or_load_external_cc0_library() -> AnimationLibrary:
	if _shared_external_cc0_checked:
		return _shared_external_cc0_library
	_shared_external_cc0_checked = true
	if ResourceLoader.exists(EXTERNAL_CC0_LIB_PATH):
		var res := ResourceLoader.load(EXTERNAL_CC0_LIB_PATH)
		if res is AnimationLibrary:
			_shared_external_cc0_library = res as AnimationLibrary
	return _shared_external_cc0_library

static func attach_external_cc0(ap: AnimationPlayer) -> void:
	if ap == null or not is_instance_valid(ap):
		return
	if ap.has_animation_library("ext"):
		return
	var ext_lib := get_or_load_external_cc0_library()
	if ext_lib != null:
		ap.add_animation_library("ext", ext_lib)

static func _find_first_skel_in_node(node: Node) -> Skeleton3D:
	if node is Skeleton3D:
		return node as Skeleton3D
	for ch in node.get_children():
		var f := _find_first_skel_in_node(ch)
		if f != null:
			return f
	return null

static func _find_first_ap_in_node(node: Node) -> AnimationPlayer:
	if node is AnimationPlayer:
		return node as AnimationPlayer
	for ch in node.get_children():
		var f := _find_first_ap_in_node(ch)
		if f != null:
			return f
	return null

static func _bone_depth_in_skel(skel: Skeleton3D, b_idx: int) -> int:
	var d := 0
	var cur := skel.get_bone_parent(b_idx)
	while cur >= 0:
		d += 1
		cur = skel.get_bone_parent(cur)
	return d

static func _resolve_ap_root_safe(ap: AnimationPlayer) -> Node:
	if ap == null or not is_instance_valid(ap):
		return null
	if ap.root_node == NodePath(".."):
		return ap.get_parent()
	if ap.root_node == NodePath("."):
		return ap
	if ap.is_inside_tree():
		return ap.get_node_or_null(ap.root_node)
	var p := ap.get_parent()
	if p != null:
		return p.get_node_or_null(ap.root_node)
	return null

static func _compute_rel_path_safe(anc: Node, desc: Node) -> String:
	if anc == null or desc == null:
		return ""
	if anc == desc:
		return "."
	var parts := PackedStringArray()
	var cur: Node = desc
	for _d in 16:
		if cur == null:
			return ""
		if cur == anc:
			parts.reverse()
			return "/".join(parts)
		parts.append(String(cur.name))
		cur = cur.get_parent()
	return ""

static func _retarget_glb_clips_for_skeleton(
	glb_path: String,
	tgt_skel: Skeleton3D,
	skel_rel_path: String,
	filter_clips: PackedStringArray,
	loop_clips: PackedStringArray
) -> AnimationLibrary:
	var out_lib := AnimationLibrary.new()
	if tgt_skel == null or not ResourceLoader.exists(glb_path):
		return out_lib
	var glb_scene := ResourceLoader.load(glb_path) as PackedScene
	if glb_scene == null:
		return out_lib
	var src_root := glb_scene.instantiate()
	if src_root == null:
		return out_lib
	var src_ap := _find_first_ap_in_node(src_root)
	var src_skel := _find_first_skel_in_node(src_root)
	var ref_root: Node = null
	if src_skel == null and ResourceLoader.exists(BASE_FIGHTER_REF_GLB_PATH):
		var ref_scene := ResourceLoader.load(BASE_FIGHTER_REF_GLB_PATH) as PackedScene
		if ref_scene != null:
			ref_root = ref_scene.instantiate()
			if ref_root != null:
				src_skel = _find_first_skel_in_node(ref_root)
	if src_skel == null or src_ap == null:
		if ref_root != null:
			ref_root.free()
		src_root.free()
		return out_lib

	var tgt_to_src: Dictionary = {}
	for t_bi in tgt_skel.get_bone_count():
		var tb_name := tgt_skel.get_bone_name(t_bi)
		var s_bi := src_skel.find_bone(tb_name)
		if s_bi >= 0:
			tgt_to_src[t_bi] = s_bi

	var topo_src: Array[int] = []
	for s_bi in src_skel.get_bone_count():
		topo_src.append(s_bi)
	topo_src.sort_custom(func(a: int, b: int) -> bool:
		return _bone_depth_in_skel(src_skel, a) < _bone_depth_in_skel(src_skel, b)
	)
	var topo_tgt: Array[int] = []
	for t_bi in tgt_skel.get_bone_count():
		topo_tgt.append(t_bi)
	topo_tgt.sort_custom(func(a: int, b: int) -> bool:
		return _bone_depth_in_skel(tgt_skel, a) < _bone_depth_in_skel(tgt_skel, b)
	)

	var src_local_rest: Array[Transform3D] = []
	src_local_rest.resize(src_skel.get_bone_count())
	var src_g_rest_inv: Dictionary = {}
	for s_bi in src_skel.get_bone_count():
		src_local_rest[s_bi] = src_skel.get_bone_rest(s_bi)
		src_g_rest_inv[s_bi] = src_skel.get_bone_global_rest(s_bi).basis.get_rotation_quaternion().inverse()

	var tgt_g_rest_q: Array[Quaternion] = []
	var tgt_l_rest_q: Array[Quaternion] = []
	tgt_g_rest_q.resize(tgt_skel.get_bone_count())
	tgt_l_rest_q.resize(tgt_skel.get_bone_count())
	for t_bi in tgt_skel.get_bone_count():
		tgt_g_rest_q[t_bi] = tgt_skel.get_bone_global_rest(t_bi).basis.get_rotation_quaternion()
		tgt_l_rest_q[t_bi] = tgt_skel.get_bone_rest(t_bi).basis.get_rotation_quaternion()

	var s_hips := src_skel.find_bone("DEF-hips")
	var t_hips := tgt_skel.find_bone("DEF-hips")
	var s_hips_rest_y := src_skel.get_bone_global_rest(s_hips).origin.y if s_hips >= 0 else 0.917
	var t_hips_g_rest := tgt_skel.get_bone_global_rest(t_hips) if t_hips >= 0 else Transform3D.IDENTITY
	var t_hips_parent := tgt_skel.get_bone_parent(t_hips) if t_hips >= 0 else -1
	var t_hips_parent_inv := tgt_skel.get_bone_global_rest(t_hips_parent).affine_inverse() if t_hips_parent >= 0 else Transform3D.IDENTITY
	var hips_scale_y := t_hips_g_rest.origin.y / maxf(s_hips_rest_y, 0.25)

	var fwd_z := 1.0
	var lua := tgt_skel.find_bone("DEF-upper_arm.L")
	if lua >= 0:
		fwd_z = 1.0 if tgt_skel.get_bone_global_rest(lua).origin.x > 0.01 else -1.0
	var flip_q := Quaternion(Vector3.UP, PI) if fwd_z < 0.0 else Quaternion.IDENTITY
	var flip_q_inv := flip_q.inverse()

	var use_filter := not filter_clips.is_empty()
	var src_posed_xf: Array[Transform3D] = []
	src_posed_xf.resize(src_skel.get_bone_count())
	var tgt_posed_q: Array[Quaternion] = []
	tgt_posed_q.resize(tgt_skel.get_bone_count())

	for aname in src_ap.get_animation_list():
		if aname == "RESET" or aname.ends_with("_RM"):
			continue
		if use_filter and not filter_clips.has(aname):
			continue
		var s_anim := src_ap.get_animation(aname)
		if s_anim == null or s_anim.length <= 0.01:
			continue

		var src_rot_tracks: Dictionary = {}
		var src_pos_tracks: Dictionary = {}
		for ti in s_anim.get_track_count():
			var tp_str := String(s_anim.track_get_path(ti))
			var c_pos := tp_str.find(":")
			if c_pos < 0:
				continue
			var s_bi := src_skel.find_bone(tp_str.substr(c_pos + 1))
			if s_bi < 0:
				continue
			var tt := s_anim.track_get_type(ti)
			if tt == Animation.TYPE_ROTATION_3D:
				src_rot_tracks[s_bi] = ti
			elif tt == Animation.TYPE_POSITION_3D:
				src_pos_tracks[s_bi] = ti

		var new_anim := Animation.new()
		new_anim.length = s_anim.length
		new_anim.loop_mode = Animation.LOOP_LINEAR if loop_clips.has(aname) else s_anim.loop_mode
		new_anim.step = 1.0 / 30.0

		var track_map_rot: Dictionary = {}
		for t_idx in topo_tgt:
			if not tgt_to_src.has(t_idx):
				continue
			var tr := new_anim.add_track(Animation.TYPE_ROTATION_3D)
			new_anim.track_set_path(tr, NodePath("%s:%s" % [skel_rel_path, tgt_skel.get_bone_name(t_idx)]))
			track_map_rot[t_idx] = tr

		var hips_pos_track := -1
		if t_hips >= 0 and s_hips >= 0:
			hips_pos_track = new_anim.add_track(Animation.TYPE_POSITION_3D)
			new_anim.track_set_path(hips_pos_track, NodePath("%s:%s" % [skel_rel_path, tgt_skel.get_bone_name(t_hips)]))

		var n_steps := maxi(2, int(round(s_anim.length * 30.0)) + 1)
		var prev_q: Dictionary = {}
		for si in n_steps:
			var t_sec := minf(float(si) / 30.0, s_anim.length)
			for s_bi in topo_src:
				var sp := src_skel.get_bone_parent(s_bi)
				var r_xf := src_local_rest[s_bi]
				var l_rot: Quaternion = s_anim.rotation_track_interpolate(int(src_rot_tracks[s_bi]), t_sec) if src_rot_tracks.has(s_bi) else r_xf.basis.get_rotation_quaternion()
				var l_pos: Vector3 = s_anim.position_track_interpolate(int(src_pos_tracks[s_bi]), t_sec) if src_pos_tracks.has(s_bi) else r_xf.origin
				var l_xf := Transform3D(Basis(l_rot), l_pos)
				src_posed_xf[s_bi] = (src_posed_xf[sp] * l_xf) if sp >= 0 else l_xf

			for t_idx in topo_tgt:
				var p_idx := tgt_skel.get_bone_parent(t_idx)
				var p_gq: Quaternion = tgt_posed_q[p_idx] if p_idx >= 0 else Quaternion.IDENTITY
				if tgt_to_src.has(t_idx):
					var s_idx: int = tgt_to_src[t_idx]
					var delta_q: Quaternion = src_posed_xf[s_idx].basis.get_rotation_quaternion() * (src_g_rest_inv[s_idx] as Quaternion)
					if fwd_z < 0.0:
						delta_q = flip_q * delta_q * flip_q_inv
					var desired_gq: Quaternion = (delta_q * tgt_g_rest_q[t_idx]).normalized()
					var local_q: Quaternion = (p_gq.inverse() * desired_gq).normalized()
					if prev_q.has(t_idx) and (prev_q[t_idx] as Quaternion).dot(local_q) < 0.0:
						local_q = -local_q
					prev_q[t_idx] = local_q
					new_anim.rotation_track_insert_key(int(track_map_rot[t_idx]), t_sec, local_q)
					tgt_posed_q[t_idx] = desired_gq
				else:
					tgt_posed_q[t_idx] = (p_gq * tgt_l_rest_q[t_idx]).normalized()

			if hips_pos_track >= 0:
				var s_hy := src_posed_xf[s_hips].origin.y
				var dy := (s_hy - s_hips_rest_y) * hips_scale_y
				var desired_g_pos := Vector3(
					t_hips_g_rest.origin.x,
					maxf(0.12, t_hips_g_rest.origin.y + dy),
					t_hips_g_rest.origin.z
				)
				new_anim.position_track_insert_key(hips_pos_track, t_sec, t_hips_parent_inv * desired_g_pos)

		out_lib.add_animation(aname, new_anim)

	if ref_root != null:
		ref_root.free()
	src_root.free()
	return out_lib

static func _ensure_mixamo_packs_for_bound_skeleton(ap: AnimationPlayer, skel: Skeleton3D) -> void:
	if ap == null or not is_instance_valid(ap) or skel == null:
		return
	var ap_root := _resolve_ap_root_safe(ap)
	var skel_rel := _compute_rel_path_safe(ap_root, skel)
	if skel_rel == "" or skel_rel == "Rig/Skeleton3D":
		MOTION_LIBRARY_LOADER.attach_to_player(ap)
		attach_mixamo_action_adventure(ap)
		attach_external_cc0(ap)
		return

	# ModularAvatarAssembler v3 skeleton (skel_rel != "Rig/Skeleton3D"): retarget cleanly with 0 track warnings!
	var hips_i := skel.find_bone("DEF-hips")
	var hips_ry := skel.get_bone_global_rest(hips_i).origin.y if hips_i >= 0 else 0.90
	var lua_i := skel.find_bone("DEF-upper_arm.L")
	var lua_rx := skel.get_bone_global_rest(lua_i).origin.x if lua_i >= 0 else 0.15
	var cache_key := "%s|%d|%.3f|%.3f" % [skel_rel, skel.get_bone_count(), hips_ry, lua_rx]

	if not ap.has_animation_library("mixamo_action_adventure"):
		var aa_retarget: AnimationLibrary = _shared_retargeted_aa_libs.get(cache_key, null) as AnimationLibrary
		if aa_retarget == null:
			aa_retarget = _retarget_glb_clips_for_skeleton(
				MIXAMO_ACTION_ADVENTURE_GLB_PATH,
				skel,
				skel_rel,
				PackedStringArray(),
				MIXAMO_AA_LOOP_CLIPS
			)
			_shared_retargeted_aa_libs[cache_key] = aa_retarget
		if aa_retarget != null:
			ap.add_animation_library("mixamo_action_adventure", aa_retarget)

	if ap.has_animation_library("mixamo_capoeira") and not ap.has_animation("mixamo_capoeira/macaco_side"):
		var cap_lib := ap.get_animation_library("mixamo_capoeira")
		var extra_lib: AnimationLibrary = _shared_retargeted_cap_extra.get(cache_key, null) as AnimationLibrary
		if extra_lib == null:
			extra_lib = _retarget_glb_clips_for_skeleton(
				MIXAMO_CAPOEIRA_GLB_PATH,
				skel,
				skel_rel,
				MIXAMO_CAPOEIRA_REACTION_CLIPS,
				PackedStringArray()
			)
			_shared_retargeted_cap_extra[cache_key] = extra_lib
		if cap_lib != null and extra_lib != null:
			for cname in extra_lib.get_animation_list():
				if not cap_lib.has_animation(cname):
					cap_lib.add_animation(cname, extra_lib.get_animation(cname))

func bind_skeleton(skel: Skeleton3D) -> void:
	_skeleton = skel
	_acc_head_attach = null
	_anim_player = null
	if skel == null:
		return
	_anim_player = _resolve_bound_anim_player(skel)
	if _anim_player != null and skel.find_bone("DEF-hips") >= 0:
		_ensure_mixamo_packs_for_bound_skeleton(_anim_player, skel)
		_enforce_mixamo_core_loop_modes(_anim_player)
	var hba := skel.get_node_or_null("HeadBoneAttach")
	if hba != null:
		_acc_head_attach = hba.get_node_or_null("AccessoryHeadAttach") as Node3D
	var bone_count: int = skel.get_bone_count()
	for slot in BoneSlot.COUNT:
		var cands: Array = BONE_CANDIDATES[slot]
		var found_idx: int = -1
		for cand_v in cands:
			var cand: String = str(cand_v)
			var idx: int = skel.find_bone(cand)
			if idx >= 0:
				found_idx = idx
				break
		if found_idx < 0:
			for cand_v in cands:
				var cand_l: String = str(cand_v).to_lower()
				for bi in bone_count:
					if skel.get_bone_name(bi).to_lower() == cand_l:
						found_idx = bi
						break
				if found_idx >= 0:
					break
		_bone_idx[slot] = found_idx
		if found_idx >= 0:
			var pi: int = skel.get_bone_parent(found_idx)
			var p_g: Quaternion = skel.get_bone_global_rest(pi).basis.orthonormalized().get_rotation_quaternion() if pi >= 0 else Quaternion.IDENTITY
			var b_rest: Transform3D = skel.get_bone_rest(found_idx)
			_parent_rest_g[slot] = p_g
			_parent_rest_g_inv[slot] = p_g.inverse()
			_local_rest_rot[slot] = b_rest.basis.orthonormalized().get_rotation_quaternion()
			_local_rest_pos[slot] = b_rest.origin

static func _enforce_mixamo_core_loop_modes(ap: AnimationPlayer) -> void:
	if ap == null or not is_instance_valid(ap):
		return
	for lc in ["mixamo/Fighting_Idle", "mixamo/Bouncing_Fight_Idle", "mixamo/Dizzy_Idle", "mixamo/Stunned", "mixamo/Standing_Block_Idle"]:
		if ap.has_animation(lc):
			var anim_l: Animation = ap.get_animation(lc)
			if anim_l != null:
				anim_l.loop_mode = Animation.LOOP_LINEAR
	for oc in [
		"mixamo/Hit_On_Side_Of_Head", "mixamo/Hit_On_Side_Of_Body", "mixamo/Big_Hit_To_Head",
		"mixamo/Hit_On_Back_Of_Head", "mixamo/Standing_React_Small_From_Front",
		"mixamo/Standing_React_Large_From_Back", "mixamo/Standing_React_Large_From_Left",
		"mixamo/Standing_React_Large_From_Right", "mixamo/Rib_Hit", "mixamo/Shoulder_Hit_And_Fall",
		"mixamo/Standing_Block_React_Large", "mixamo/Dying", "mixamo/Fall_Flat", "mixamo/Tripping",
		"mixamo/Head_Hit", "mixamo/Hit_To_Body", "mixamo/Stomach_Hit", "mixamo/Kidney_Hit",
		"mixamo/Standing_React_Large_From_Front", "mixamo/Receive_Uppercut_To_The_Face",
		"mixamo/Flying_Back_Death", "mixamo/Sweep_Fall", "mixamo/Knocked_Down",
		"mixamo/Getting_Up", "mixamo/Kip_Up",
	]:
		if ap.has_animation(oc):
			var anim_o: Animation = ap.get_animation(oc)
			if anim_o != null:
				anim_o.loop_mode = Animation.LOOP_NONE

func notify_hit_reaction() -> void:
	_hit_snap_pending = true
	_hit_alt_sign = -_hit_alt_sign

func reset_pose() -> void:
	_reset_targets()
	_cur_hips_y_offset = 0.0
	_w_hips = 0.0
	_w_spine = 0.0
	_w_head = 0.0
	_w_arm_l = 0.0
	_w_arm_r = 0.0
	_w_leg_l = 0.0
	_w_leg_r = 0.0
	_cur_hips = Vector3.ZERO
	_cur_spine = Vector3.ZERO
	_cur_head = Vector3.ZERO
	_cur_sh_l = Vector3.ZERO
	_cur_ua_l = Vector3.ZERO
	_cur_fa_l = Vector3.ZERO
	_cur_hand_l = Vector3.ZERO
	_cur_sh_r = Vector3.ZERO
	_cur_ua_r = Vector3.ZERO
	_cur_fa_r = Vector3.ZERO
	_cur_hand_r = Vector3.ZERO
	_cur_th_l = Vector3.ZERO
	_cur_sn_l = Vector3.ZERO
	_cur_ft_l = Vector3.ZERO
	_cur_th_r = Vector3.ZERO
	_cur_sn_r = Vector3.ZERO
	_cur_ft_r = Vector3.ZERO
	out_body_pos = Vector3.ZERO
	out_body_rot = Vector3.ZERO
	out_body_scale = Vector3.ONE
	out_leg_ik_l = LEG_NONE
	out_leg_ik_r = LEG_NONE
	out_leg_ik_h_l = 0.0
	out_leg_ik_h_r = 0.0
	out_leg_ik_w = 0.0
	out_contact_fit = 0.0
	_was_active_spin = false
	_hit_snap_pending = false
	_snap_idle_next = true
	_last_attack_id = ""
	_last_attack_style = ""
	_last_phase = ""
	_last_mixamo_clip = ""
	_mixamo_clip_elapsed = 0.0
	active_hit_variant = ""
	active_guard_recoil = 0.0
	active_hit_prog_hint = 0.0
	_last_eval_hit_seq = -1
	if _skeleton != null:
		var hips_i: int = _bone_idx[BoneSlot.HIPS]
		if hips_i >= 0:
			_skeleton.set_bone_pose_position(hips_i, _local_rest_pos[BoneSlot.HIPS])
		_hips_pos_dirty = false
		for slot in BoneSlot.COUNT:
			var bi: int = _bone_idx[slot]
			if bi >= 0:
				_skeleton.set_bone_pose_rotation(bi, _local_rest_rot[slot])

static func normalize_hit_kind(kind: String) -> String:
	if kind == "":
		return ""
	var low := kind.to_lower()
	if low in HIT_KINDS:
		return low
	return "light"

static func resolve_motion_style(
	explicit_style: String,
	attack_id: String,
	weapon_archetype: String,
	combo_step: int,
	state: int = 4
) -> String:
	if explicit_style != "":
		var low := explicit_style.to_lower()
		if low in MOTION_STYLES:
			return low
	return infer_motion_style(attack_id, weapon_archetype, combo_step, state)

static func infer_motion_style(
	attack_id: String,
	weapon_archetype: String,
	combo_step: int,
	state: int = 4
) -> String:
	if state == 6 or state == 7 or state == 12:
		return "grab_throw"

	var is_sword: bool = (weapon_archetype == "sword" or weapon_archetype == "dual_sword")
	var is_heavy: bool = (weapon_archetype == "heavy")
	var is_bladed_or_heavy: bool = is_sword or is_heavy

	match attack_id:
		"jw_heavy_cmd_grab":
			return "mixamo_shoulder_throw"
		"grab", "throw", "grab_throw", "c_grab", "a_s_shambles_grab":
			return "grab_throw"
		"air_x", "x_chase", "x_chase_2":
			return "overhead_slam" if is_heavy else "air_dive_kick"
		"j_z_hammer", "j_z_axe", "j_z_magma", "j_z_oodama", "j_z_shinra", "j_z_windwall", "j_z_prism", "j_z_zed_drop", "a_b_leesin_e", "d_z_safeguard":
			return "overhead_slam"
		"j_z_tempest", "a_s_leesin_q2":
			return "air_dive_kick"
		"x3", "z_hammer", "a_b_smash", "bat_swing", "z_kaido_flaming_dragon", "d_z_kaido_ragnaraku", "a_b_kaido_gust", "z_susanoo":
			return "overhead_slam"
		"x2", "cx_branch", "charge_break", "a_b_storm", "z_kirin":
			return "uppercut_launch"
		"x1":
			if is_heavy:
				return "overhead_slam"
			elif is_sword:
				return "iaido_draw_slash"
			return "uppercut_launch"
		"z_dragon_kick", "a_s_yata", "d_z_light_kick":
			return "roundhouse_kick"
		"c4":
			if is_sword:
				return "uppercut_launch"
			elif is_heavy:
				return "spin_slash_360"
			return "roundhouse_kick"
		"d_x":
			return "spin_slash_360" if is_bladed_or_heavy else "roundhouse_kick"
		"air_c":
			if is_sword:
				return "spin_slash_360"
			elif weapon_archetype == "fist":
				return "roundhouse_kick"
			return "kunai_throw"
		"d_z_cyclone", "a_b_tatsumaki", "z_sanzen", "a_s_pound", "c_chase", "d_z_gale", "a_b_zed_e":
			return "spin_slash_360"
		"a_s_yasuo_q3", "z_death_mark", "z_cyber", "a_s_shanks_slash", "z_kamusari", "d_z_gryphon", "a_s_hiraishin", "a_s_shambles", "d_z_crow_dash", "d_z_injection", "a_b_radio", "a_b_murakumo":
			return "iaido_draw_slash"
		"c3", "z_flame", "z_gatling", "z_ryusei", "a_s_clone", "d_z_asura", "z_last_breath":
			return "rapid_flurry"
		"a_s_zed_q", "a_s_twin", "a_s_partisan", "a_s_lux_q", "z_yasakani", "j_z_yasakani", "a_s_pull", "a_s_bansho":
			return "kunai_throw"
		"a_b_rasengan", "d_z_rasengan", "z_rasenshuriken", "a_b_chidori", "d_z_lightning", "a_s_pistol", "a_s_fireball", "a_s_meigo", "a_b_eruption", "a_b_icetime", "z_iceage", "d_z_ice_capsule", "z_emperor", "z_chibaku", "a_b_shinra":
			return "rasengan_charge"
		"z_final_spark", "a_b_laser", "j_z_rain", "a_b_lux_e", "a_s_leesin_q", "a_s_kaido_bolo", "z_bijuu_beam", "a_s_itachi_fireball", "a_b_amaterasu", "a_b_shanks_haki":
			return "beam_cast"
		"guard_counter":
			return "guard_counter"
		"d_c":
			return "iaido_draw_slash" if is_sword else "dash_shoulder_ram"
		"d_z_eruption", "d_z_hound", "d_z_jet", "d_z_spark", "d_z_zed_dash", "d_z_phantom", "a_b_yasuo_e":
			return "dash_shoulder_ram"
		"c1", "x_chase_1":
			return "iaido_draw_slash" if is_sword else "jab_left"
		"c2", "c5":
			if is_heavy and attack_id == "c5":
				return "overhead_slam"
			return "cross_right"

	if attack_id.begins_with("j_z_"):
		return "air_dive_kick"
	if attack_id.begins_with("d_z_"):
		return "iaido_draw_slash" if is_sword else "dash_shoulder_ram"
	if attack_id.begins_with("a_s_"):
		return "kunai_throw"
	if attack_id.begins_with("a_b_"):
		return "rasengan_charge"
	if attack_id.begins_with("z_"):
		return "spin_slash_360" if is_sword else "beam_cast"

	if combo_step > 0:
		match combo_step % 4:
			0:
				return "jab_left"
			1:
				return "cross_right"
			2:
				return "rapid_flurry"
			_:
				return "spin_slash_360" if is_bladed_or_heavy else "roundhouse_kick"
	return "cross_right"

static func is_mixamo_style(style_name: String) -> bool:
	return style_name.begins_with("mixamo_") or style_name.begins_with("mocap_")

static func is_mixamo_clip_name(clip_name: String) -> bool:
	return (
		clip_name.begins_with("mixamo/")
		or clip_name.begins_with("mixamo_capoeira/")
		or clip_name.begins_with("mixamo_action_adventure/")
		or clip_name.begins_with("ext/")
		or clip_name in ["cmu/tkd_jump_spin_kick", "cmu/tkd_spin_kick_combo"]
	)

static func _pick_mixamo_style_clips(low_style: String) -> PackedStringArray:
	match low_style:
		"mixamo_lead_jab":
			return _CLIPS_MIXAMO_LEAD_JAB
		"mixamo_cross_punch":
			return _CLIPS_MIXAMO_CROSS_PUNCH
		"mixamo_hook_punch":
			return _CLIPS_MIXAMO_HOOK_PUNCH
		"mixamo_uppercut":
			return _CLIPS_MIXAMO_UPPERCUT
		"mixamo_roundhouse_kick":
			return _CLIPS_MIXAMO_ROUNDHOUSE_KICK
		"mixamo_mma_kick":
			return _CLIPS_MIXAMO_MMA_KICK
		"mixamo_chapa_giratoria":
			return _CLIPS_MIXAMO_CHAPA_GIRATORIA
		"mixamo_flying_kick":
			return _CLIPS_MIXAMO_FLYING_KICK
		"mixamo_mutant_swiping":
			return _CLIPS_MIXAMO_MUTANT_SWIPING
		"mixamo_elbow_punch":
			return _CLIPS_MIXAMO_ELBOW_PUNCH
		"mixamo_body_jab_cross":
			return _CLIPS_MIXAMO_BODY_JAB_CROSS
		"mixamo_side_kick":
			return _CLIPS_MIXAMO_SIDE_KICK
		"mixamo_spinning_back_kick":
			return _CLIPS_MIXAMO_SPINNING_BACK_KICK
		"mixamo_drop_kick":
			return _CLIPS_MIXAMO_DROP_KICK
		"mixamo_hurricane_kick":
			return _CLIPS_MIXAMO_HURRICANE_KICK
		"mixamo_knee_jabs_uppercut":
			return _CLIPS_MIXAMO_KNEE_JABS_UPPERCUT
		"mixamo_shoulder_throw":
			return _CLIPS_MIXAMO_SHOULDER_THROW
		"mixamo_martelo_kick":
			return _CLIPS_MIXAMO_MARTELO_KICK
		"mixamo_chapa_kick":
			return _CLIPS_MIXAMO_CHAPA_KICK
		"mixamo_bencao_kick":
			return _CLIPS_MIXAMO_BENCAO_KICK
		"mixamo_armada_kick":
			return _CLIPS_MIXAMO_ARMADA_KICK
		"mixamo_meia_lua":
			return _CLIPS_MIXAMO_MEIA_LUA
		"mocap_tkd_jump_spin_kick":
			return _CLIPS_MOCAP_TKD_JUMP_SPIN_KICK
		"mocap_tkd_spin_combo":
			return _CLIPS_MOCAP_TKD_SPIN_COMBO
		"mocap_accad_axe_kick":
			return _CLIPS_MOCAP_ACCAD_AXE_KICK
		"mocap_accad_body_hook":
			return _CLIPS_MOCAP_ACCAD_BODY_HOOK
		"mocap_m2m_ground_pound":
			return _CLIPS_MOCAP_M2M_GROUND_POUND
	return _CLIPS_MIXAMO_CROSS_PUNCH

func _resolve_effective_hit_variant(hit_kind: String, is_on_floor: bool, state: int = 9) -> String:
	var hk: String = hit_kind.to_lower()
	var hv: String = active_hit_variant.to_lower()
	if hk in ["screw_spin", "screw_slide", "escape_backflip", "escape_tech_stand"]:
		return hk
	if state == 8 and (active_guard_recoil > 0.001 or hv == "hit_guard_block" or hk == "hit_guard_block"):
		return "hit_guard_block"
	if state == 10 or hk in ["downed", "hit_downed_otg", "getup"]:
		if hv == "getup" or hk == "getup":
			return "getup"
		if hv == "hit_downed_otg" or hk == "hit_downed_otg":
			return "hit_downed_otg"
		return "downed"
	var chosen: String = hv if hv != "" else hk
	if chosen in [
		"hit_light_l", "hit_light_r", "hit_body_l", "hit_body_r", "hit_heavy_head",
		"hit_back", "hit_side_heavy", "hit_guard_block", "hit_guard_break",
		"hit_crumple", "hit_kneel", "hit_low_trip", "hit_launch", "hit_air_juggle",
		"hit_knockback", "hit_wall_splat", "hit_bounce", "hit_downed_otg", "getup",
	]:
		# 1255_P0 §3.1 Victim State-First Override: airborne victims NEVER play standing clips!
		if not is_on_floor and chosen in [
			"hit_light_l", "hit_light_r", "hit_body_l", "hit_body_r", "hit_heavy_head",
			"hit_back", "hit_side_heavy", "hit_guard_break", "hit_crumple", "hit_kneel", "hit_low_trip",
		]:
			if hk == "ground_bounce":
				return "hit_bounce"
			if hk == "launch":
				return "hit_launch"
			if hk == "knockback":
				return "hit_knockback"
			return "hit_air_juggle"
		return chosen
	if not is_on_floor:
		match hk:
			"ground_bounce":
				return "hit_bounce"
			"launch":
				return "hit_launch"
			"knockback":
				return "hit_knockback"
			"wall_splat":
				return "hit_wall_splat"
			_:
				return "hit_air_juggle"
	match hk:
		"light":
			return "hit_light_l" if _hit_alt_sign >= 0.0 else "hit_light_r"
		"body_crumple":
			return "hit_crumple"
		"low_stagger":
			return "hit_low_trip"
		"heavy":
			return "hit_heavy_head"
		"kneel":
			return "hit_kneel"
		"launch":
			return "hit_launch"
		"air_hit":
			return "hit_air_juggle"
		"knockback":
			return "hit_knockback"
		"ground_bounce":
			return "hit_bounce"
		"wall_splat":
			return "hit_wall_splat"
	return "hit_light_l"

func _pick_mixamo_hit_variant_clips(eff_var: String) -> PackedStringArray:
	var seq_idx: int = maxi(active_hit_seq, 0)
	match eff_var:
		"hit_light_l":
			if seq_idx > 0:
				match posmod(seq_idx - 1, 3):
					0:
						return _CLIPS_MIXAMO_HIT_LIGHT_FRONT
					1:
						return _CLIPS_MIXAMO_HIT_HEAD
					_:
						return _CLIPS_MIXAMO_HIT_LIGHT_SIDE
			return _CLIPS_MIXAMO_HIT_LIGHT_FRONT
		"hit_light_r":
			if seq_idx > 0:
				match posmod(seq_idx - 1, 3):
					0:
						return _CLIPS_MIXAMO_HIT_LIGHT_SIDE
					1:
						return _CLIPS_MIXAMO_HIT_HEAD
					_:
						return _CLIPS_MIXAMO_HIT_LIGHT_FRONT
			return _CLIPS_MIXAMO_HIT_LIGHT_SIDE
		"hit_body_l":
			if absf(active_hit_dir_local.x) < 0.25 and seq_idx > 0:
				return _CLIPS_MIXAMO_HIT_BODY if (seq_idx % 2 == 1) else _CLIPS_MIXAMO_HIT_BODY_LEFT
			return _CLIPS_MIXAMO_HIT_BODY_LEFT
		"hit_body_r":
			if absf(active_hit_dir_local.x) < 0.25 and seq_idx > 0:
				return _CLIPS_MIXAMO_HIT_STOMACH if (seq_idx % 2 == 1) else _CLIPS_MIXAMO_HIT_BODY_RIGHT
			return _CLIPS_MIXAMO_HIT_BODY_RIGHT
		"hit_heavy_head":
			return _CLIPS_MIXAMO_HIT_HEAVY_HEAD
		"hit_back":
			return _CLIPS_MIXAMO_HIT_BACK_HEAVY if active_is_heavy_hit else _CLIPS_MIXAMO_HIT_BACK_LIGHT
		"hit_side_heavy":
			# Character local +X = Left, -X = Right. Hit pushing toward Right (local.x <= 0) came from Left!
			return _CLIPS_MIXAMO_HIT_SIDE_LEFT if active_hit_dir_local.x <= 0.0 else _CLIPS_MIXAMO_HIT_SIDE_RIGHT
		"hit_guard_block":
			return _CLIPS_MIXAMO_GUARD_BLOCK_REACT
		"hit_guard_break":
			return _CLIPS_MIXAMO_GUARD_BREAK_START if active_hit_prog_hint < 0.42 else _CLIPS_MIXAMO_GUARD_BREAK_LOOP
		"hit_crumple":
			return _CLIPS_MIXAMO_HIT_CRUMPLE_ALT if (seq_idx > 0 and seq_idx % 2 == 0) else _CLIPS_MIXAMO_HIT_CRUMPLE
		"hit_kneel":
			return _CLIPS_MIXAMO_HIT_KNEEL
		"hit_low_trip":
			return _CLIPS_MIXAMO_HIT_LOW_TRIP
		"hit_launch":
			if active_vel_y <= 0.5 and active_hit_prog_hint >= 0.48:
				return _CLIPS_MIXAMO_FALL_AIR
			return _CLIPS_MIXAMO_HIT_LAUNCH
		"hit_air_juggle":
			return _CLIPS_MIXAMO_HIT_AIR if active_hit_prog_hint < 0.55 else _CLIPS_MIXAMO_FALL_AIR
		"hit_knockback":
			return _CLIPS_MIXAMO_HIT_KNOCKBACK_ALT if (seq_idx > 0 and seq_idx % 2 == 0) else _CLIPS_MIXAMO_HIT_KNOCKBACK
		"hit_wall_splat":
			return _CLIPS_MIXAMO_HIT_WALL
		"hit_bounce":
			return _CLIPS_MIXAMO_HIT_BOUNCE if active_hit_prog_hint < 0.45 else _CLIPS_MIXAMO_HIT_BOUNCE_RISE
		"hit_downed_otg":
			return _CLIPS_MIXAMO_HIT_DOWNED_OTG
		"downed":
			return _CLIPS_MIXAMO_DOWNED_ALT if _hit_alt_sign < 0.0 else _CLIPS_MIXAMO_DOWNED
		"getup":
			return _CLIPS_MIXAMO_KIP_UP if body_morph_profile == "body_agile" else _CLIPS_MIXAMO_GETUP
		"screw_spin":
			return _CLIPS_MIXAMO_HIT_SCREW_SPIN
		"escape_backflip":
			return _CLIPS_MIXAMO_ESCAPE_BACKFLIP
		"escape_tech_stand":
			return _CLIPS_MIXAMO_ESCAPE_TECH_STAND
	return _CLIPS_MIXAMO_HIT_LIGHT_FRONT

func pick_base_clip_candidates(
	state: int,
	attack_phase: String,
	motion_style: String,
	weapon_archetype: String,
	hit_kind: String,
	is_on_floor: bool = true,
	move_speed_ratio: float = 1.0
) -> PackedStringArray:
	var low_style: String = motion_style.to_lower()
	if state == 8 and body_morph_profile != "" and low_style != "guard_counter":
		if active_guard_recoil > 0.001 or active_hit_variant == "hit_guard_block" or hit_kind == "hit_guard_block":
			return _CLIPS_MIXAMO_GUARD_BLOCK_REACT
		return _CLIPS_MIXAMO_GUARD
	if hit_kind != "":
		if body_morph_profile != "" and hit_kind != "screw_slide":
			var eff_var: String = _resolve_effective_hit_variant(hit_kind, is_on_floor, state)
			return _pick_mixamo_hit_variant_clips(eff_var)
		match hit_kind:
			"light", "body_crumple", "low_stagger", "hit_light_l", "hit_light_r", "hit_body_l", "hit_body_r", "hit_crumple", "hit_low_trip":
				return _CLIPS_HIT_LIGHT
			"heavy", "hit_heavy_head", "hit_back", "hit_side_heavy", "hit_guard_break":
				return _CLIPS_HIT_HEAVY
			"kneel", "hit_kneel":
				return _CLIPS_HIT_KNEEL
			"downed", "screw_slide", "hit_downed_otg":
				return _CLIPS_HIT_DOWNED
			"launch", "knockback", "air_hit", "screw_spin", "escape_backflip", "hit_launch", "hit_air_juggle", "hit_knockback":
				return _CLIPS_JUMP_HIT
			"wall_splat", "ground_bounce", "escape_tech_stand", "hit_wall_splat", "hit_bounce", "getup", "hit_guard_block":
				return _CLIPS_IDLE_HIT

	if state == 8 or low_style == "guard_counter":
		return _CLIPS_GUARD_COUNTER
	if body_morph_profile != "":
		if low_style in ["dodge_backward", "backdash", "dodging_back"]:
			return _CLIPS_MIXAMO_DODGE_BACK
		if low_style in ["kip_up"]:
			return _CLIPS_MIXAMO_KIP_UP
		if state == 14 or low_style in ["roll", "ukemi", "wakeup_roll", "dodge", "dodge_forward", "dodge_left", "dodge_right"]:
			return _CLIPS_MIXAMO_KIP_UP if body_morph_profile == "body_agile" else _CLIPS_MIXAMO_ROLL
		if low_style in ["getup", "getting_up"]:
			return _CLIPS_MIXAMO_KIP_UP if body_morph_profile == "body_agile" else _CLIPS_MIXAMO_GETUP
		if low_style in ["jump_start", "jumping_up"]:
			return _CLIPS_MIXAMO_JUMP_START
		if low_style in ["jump", "jump_air", "idle_air", "dash_air", "fall", "falling", "falling_idle"]:
			return _CLIPS_MIXAMO_FALL_AIR
		if low_style in ["land", "jump_land", "hard_landing"]:
			return _CLIPS_MIXAMO_LAND
	if state == 14 or low_style == "dodge" or low_style == "dodge_forward":
		return _CLIPS_DODGE_FWD
	if low_style == "dodge_backward":
		return _CLIPS_DODGE_BACK
	if low_style == "dodge_left":
		return _CLIPS_DODGE_LEFT
	if low_style == "dodge_right":
		return _CLIPS_DODGE_RIGHT
	if low_style == "awakening" or low_style == "taunt":
		return _CLIPS_AWAKENING_TAUNT

	if state == 4:
		if is_mixamo_style(low_style):
			return _pick_mixamo_style_clips(low_style)
		if body_morph_profile != "" and low_style == "roundhouse_kick":
			return _CLIPS_MIXAMO_ROUNDHOUSE_KICK
		if body_morph_profile != "" or low_style in PROCEDURAL_SIGNATURE_STYLES:
			return _CLIPS_IDLE_ONLY
		if low_style == "beam_cast":
			return _CLIPS_MAGIC_BEAM
		if low_style == "rasengan_charge":
			return _CLIPS_MAGIC_CHARGE
		if low_style == "kunai_throw":
			return _CLIPS_UNARMED_THROW
		if low_style == "grab_throw":
			return _CLIPS_GRAB_THROW

		# Elite 6 mercenary-specific basic-attack clip routing
		if stance_profile != "":
			match stance_profile:
				"lol_leesin":
					match low_style:
						"jab_left", "iaido_draw_slash":
							return _CLIPS_LEESIN_PALM
						"uppercut_launch", "air_dive_kick", "overhead_slam":
							return _CLIPS_LEESIN_HEAVY_KICK
						"rapid_flurry":
							return _CLIPS_LEESIN_FLURRY
						"dash_shoulder_ram":
							return _CLIPS_LEESIN_KICK
						_:
							return _CLIPS_LEESIN_KICK
				"op_kaido":
					match low_style:
						"overhead_slam", "uppercut_launch":
							return _CLIPS_HEAVY_CHOP
						"spin_slash_360":
							return _CLIPS_HEAVY_SPIN
						"dash_shoulder_ram", "iaido_draw_slash":
							return _CLIPS_HEAVY_STAB
						_:
							return _CLIPS_HEAVY_SLICE
				"lol_zed":
					match low_style:
						"jab_left", "iaido_draw_slash":
							return _CLIPS_DUAL_A
						"cross_right", "rapid_flurry", "overhead_slam", "uppercut_launch":
							return _CLIPS_DUAL_B
						"dash_shoulder_ram":
							return _CLIPS_DUAL_C
						"spin_slash_360":
							return _CLIPS_DUAL_SPIN
						_:
							return _CLIPS_DUAL_A
				"op_law":
					match low_style:
						"jab_left", "dash_shoulder_ram", "iaido_draw_slash":
							return _CLIPS_SWORD_C
						"cross_right", "uppercut_launch":
							return _CLIPS_SWORD_A
						"overhead_slam":
							return _CLIPS_SWORD_HEAVY
						"spin_slash_360":
							return _CLIPS_SWORD_SPIN
						_:
							return _CLIPS_SWORD_B
				"op_shanks":
					match low_style:
						"jab_left", "iaido_draw_slash":
							return _CLIPS_SHANKS_A
						"cross_right", "rapid_flurry":
							return _CLIPS_SHANKS_B
						"dash_shoulder_ram":
							return _CLIPS_SHANKS_DASH
						_:
							return _CLIPS_SHANKS_C
				"op_luffy":
					match low_style:
						"roundhouse_kick", "air_dive_kick":
							return _CLIPS_KICK_FRONT
						"rapid_flurry":
							return _CLIPS_LUFFY_FLURRY
						"uppercut_launch", "overhead_slam":
							return _CLIPS_PUNCH_SLAM
						_:
							return _CLIPS_LUFFY_PUNCH

		if low_style == "roundhouse_kick":
			return _CLIPS_KICK_ROUNDHOUSE
		if low_style == "air_dive_kick":
			return _CLIPS_KICK_DIVE

		if weapon_archetype == "heavy":
			match low_style:
				"overhead_slam", "uppercut_launch":
					return _CLIPS_HEAVY_CHOP
				"spin_slash_360":
					return _CLIPS_HEAVY_SPIN
				"dash_shoulder_ram", "iaido_draw_slash":
					return _CLIPS_HEAVY_STAB
				"jab_left", "cross_right", "rapid_flurry":
					return _CLIPS_HEAVY_SLICE
				_:
					return _CLIPS_SWORD_IDLE if attack_phase == "recovery" else _CLIPS_HEAVY_CHOP

		if weapon_archetype == "dual_sword":
			match low_style:
				"jab_left", "iaido_draw_slash":
					return _CLIPS_DUAL_A
				"cross_right", "rapid_flurry", "overhead_slam", "uppercut_launch":
					return _CLIPS_DUAL_B
				"dash_shoulder_ram":
					return _CLIPS_DUAL_C
				"spin_slash_360":
					return _CLIPS_DUAL_SPIN
				_:
					return _CLIPS_SWORD_IDLE if attack_phase == "recovery" else _CLIPS_DUAL_A

		if weapon_archetype == "sword":
			match low_style:
				"jab_left":
					return _CLIPS_SWORD_A
				"cross_right", "rapid_flurry":
					return _CLIPS_SWORD_B
				"iaido_draw_slash":
					return _CLIPS_SWORD_IAIDO
				"uppercut_launch", "overhead_slam":
					return _CLIPS_SWORD_HEAVY
				"dash_shoulder_ram":
					return _CLIPS_SWORD_DASH
				"spin_slash_360":
					return _CLIPS_SWORD_SPIN
				_:
					return _CLIPS_SWORD_IDLE if attack_phase == "recovery" else _CLIPS_SWORD_A

		match low_style:
			"jab_left":
				return _CLIPS_PUNCH_JAB
			"cross_right":
				return _CLIPS_PUNCH_CROSS
			"uppercut_launch":
				return _CLIPS_PUNCH_UPPER
			"overhead_slam":
				return _CLIPS_PUNCH_SLAM
			"rapid_flurry":
				return _CLIPS_PUNCH_FLURRY
			"iaido_draw_slash":
				return _CLIPS_PUNCH_KNIFEHAND
			"dash_shoulder_ram":
				return _CLIPS_DASH_SHOULDER
			"spin_slash_360":
				return _CLIPS_HEAVY_SPIN
			_:
				return _CLIPS_PUNCH_CROSS

	# 0824_P0 §2-③ & 0837: Mixamo Core + Action Adventure Pack locomotion, combat stance, dodge, jump, fall, land & brake routing
	if body_morph_profile != "":
		match state:
			0: # IDLE / AIR IDLE
				if not is_on_floor:
					return _CLIPS_MIXAMO_FALL_AIR
				return _CLIPS_MIXAMO_IDLE_AGILE if body_morph_profile == "body_agile" else _CLIPS_MIXAMO_IDLE
			1: # MOVE (Walk / Run / Airborne)
				if not is_on_floor:
					return _CLIPS_MIXAMO_FALL_AIR
				if low_style == "walk" or (move_speed_ratio > 0.0 and move_speed_ratio < 0.58):
					return _CLIPS_MIXAMO_WALK
				return _CLIPS_MIXAMO_RUN
			2, 5: # DASH / CHASE_DASH (Sprint / Backdash / Air Dash)
				if not is_on_floor:
					return _CLIPS_MIXAMO_FALL_AIR
				if low_style in ["dodge_backward", "backdash", "dodging_back"]:
					return _CLIPS_MIXAMO_DODGE_BACK
				return _CLIPS_MIXAMO_SPRINT
			3: # BRAKE
				return _CLIPS_MIXAMO_BRAKE
			9: # STUNNED fallback
				return _CLIPS_MIXAMO_FALL_AIR if not is_on_floor else _CLIPS_MIXAMO_HIT_HEAD
			10: # DOWNED
				return _CLIPS_MIXAMO_DOWNED
			11: # CHARGING (preserves 3-body D-Hold Guard-Break windup telegraph)
				return _CLIPS_IDLE_ONLY
	return _CLIPS_IDLE_ONLY

static func _recovery_snap_u(p: float, hold_frac: float = 0.16) -> float:
	# MOT-04: Brief 16% natural follow-through settle (2-3f), then smooth continuous recovery (NO 60% robotic freeze!)
	if p <= hold_frac:
		return 0.0
	var raw: float = clampf((p - hold_frac) / maxf(1.0 - hold_frac, 0.01), 0.0, 1.0)
	return raw * raw * (3.0 - 2.0 * raw)


func _get_active_mixamo_clip() -> String:
	if (_anim_player == null or not is_instance_valid(_anim_player) or _anim_player.is_queued_for_deletion()) and _skeleton != null and is_instance_valid(_skeleton):
		_anim_player = _resolve_bound_anim_player(_skeleton)
		if _anim_player != null and _skeleton.find_bone("DEF-hips") >= 0:
			_ensure_mixamo_packs_for_bound_skeleton(_anim_player, _skeleton)
			_enforce_mixamo_core_loop_modes(_anim_player)
	if _anim_player == null or not is_instance_valid(_anim_player):
		return ""
	var cur: String = str(_anim_player.current_animation)
	if is_mixamo_clip_name(cur):
		return cur
	return ""

func _get_active_mocap_clip() -> String:
	if _anim_player == null or not is_instance_valid(_anim_player):
		return ""
	var cur: String = str(_anim_player.current_animation)
	if cur.begins_with("kk/") or cur.begins_with("cmu/"):
		return cur
	if stance_profile == "op_shanks" and cur.begins_with("ual2/Sword_"):
		return cur
	return ""

static func _get_mixamo_attack_window(clip_name: String) -> PackedFloat32Array:
	# Exact 5-point normalized curve [windup_start, windup_end, active_start, active_end, rec_end]
	# calibrated 1:1 to each clip's measured peak limb extension (u_peak == lerpf(mw[2], mw[3], impact_progress)).
	match clip_name:
		"mixamo/Lead_Jab":
			return PackedFloat32Array([0.02, 0.20, 0.24, 0.66, 0.96])
		"mixamo/Cross_Punch":
			return PackedFloat32Array([0.24, 0.50, 0.52, 0.66, 0.95])
		"mixamo/Hook_Punch":
			return PackedFloat32Array([0.22, 0.45, 0.47, 0.62, 0.96])
		"mixamo/Uppercut":
			return PackedFloat32Array([0.14, 0.29, 0.30, 0.44, 0.95])
		"mixamo/Roundhouse_Kick":
			return PackedFloat32Array([0.18, 0.38, 0.40, 0.53, 0.88])
		"mixamo/Mma_Kick":
			return PackedFloat32Array([0.16, 0.37, 0.39, 0.51, 0.92])
		"mixamo/Chapa_Giratoria_2":
			return PackedFloat32Array([0.46, 0.69, 0.71, 0.85, 0.99])
		"mixamo/Flying_Kick":
			return PackedFloat32Array([0.03, 0.18, 0.19, 0.35, 0.88])
		"mixamo/Mutant_Swiping":
			return PackedFloat32Array([0.24, 0.43, 0.44, 0.57, 0.92])
		"mixamo/Elbow_Punch":
			return PackedFloat32Array([0.16, 0.38, 0.40, 0.53, 0.94])
		"mixamo/Body_Jab_Cross":
			return PackedFloat32Array([0.04, 0.18, 0.20, 0.42, 0.94])
		"mixamo/Side_Kick":
			return PackedFloat32Array([0.10, 0.28, 0.30, 0.44, 0.92])
		"mixamo/Kicking":
			return PackedFloat32Array([0.24, 0.48, 0.50, 0.64, 0.94])
		"mixamo/Drop_Kick":
			return PackedFloat32Array([0.20, 0.41, 0.43, 0.57, 0.92])
		"mixamo/Hurricane_Kick":
			return PackedFloat32Array([0.36, 0.67, 0.69, 0.84, 0.98])
		"mixamo/Knee_Jabs_To_Uppercut":
			return PackedFloat32Array([0.04, 0.15, 0.17, 0.35, 0.72])
		"mixamo/Shoulder_Throw_Aggressor":
			return PackedFloat32Array([0.18, 0.40, 0.42, 0.66, 0.94])
		"mixamo_capoeira/martelo_2":
			return PackedFloat32Array([0.08, 0.28, 0.30, 0.48, 0.92])
		"mixamo_capoeira/chapa_2":
			return PackedFloat32Array([0.08, 0.30, 0.34, 0.56, 0.95])
		"mixamo_capoeira/bencao":
			return PackedFloat32Array([0.08, 0.30, 0.34, 0.54, 0.94])
		"mixamo_capoeira/armada", "mixamo_capoeira/meia_lua_de_compasso":
			return PackedFloat32Array([0.18, 0.42, 0.45, 0.62, 0.95])
		"cmu/tkd_jump_spin_kick", "cmu/tkd_spin_kick_combo":
			return PackedFloat32Array([0.10, 0.34, 0.38, 0.62, 0.95])
		"ext/accad_axe_kick":
			return PackedFloat32Array([0.10, 0.34, 0.38, 0.58, 0.94])
		"ext/accad_body_hook_left":
			return PackedFloat32Array([0.08, 0.28, 0.32, 0.54, 0.94])
		"ext/m2m_attack_ground_pound":
			return PackedFloat32Array([0.10, 0.34, 0.38, 0.60, 0.95])
	return PackedFloat32Array([0.08, 0.32, 0.35, 0.56, 0.95])

func _sync_mixamo_pose(
	clip_name: String,
	state: int,
	attack_phase: String,
	phase_progress: float,
	attack_progress: float,
	in_hit: bool,
	hit_kind: String,
	hit_progress: float,
	anim_time: float,
	move_speed_ratio: float
) -> void:
	if _anim_player == null or not is_instance_valid(_anim_player) or clip_name == "":
		return
	var anim: Animation = _anim_player.get_animation(clip_name)
	if anim == null or anim.length <= 0.01:
		return
	var hp: float = clampf(hit_progress, 0.0, 1.0)
	var u: float = 0.0
	if state == 4 and not in_hit:
		var mw: PackedFloat32Array = _get_mixamo_attack_window(clip_name)
		var pp: float = clampf(phase_progress, 0.0, 1.0)
		u = clampf(attack_progress, 0.0, 1.0)
		if attack_phase == "windup":
			u = lerpf(mw[0], mw[1], pp)
			out_contact_fit = 0.34 * pp
			out_contact_fit_max = 0.28
		elif attack_phase == "active":
			u = lerpf(mw[2], mw[3], pp)
			out_contact_fit = 0.94
			out_contact_fit_max = 0.52
		elif attack_phase == "recovery":
			var rec_u: float = _recovery_snap_u(pp, 0.12)
			u = lerpf(mw[3], mw[4], rec_u)
	elif state == 8 and clip_name == "mixamo/Standing_Block_React_Large":
		var gr_p: float = clampf(1.0 - (active_guard_recoil / 0.28), 0.0, 1.0) if active_guard_recoil > 0.001 else hp
		u = lerpf(0.08, 0.86, gr_p)
	elif state == 8 and clip_name == "mixamo/Center_Block":
		u = 0.72 + 0.035 * sin(anim_time * 3.2)
	elif state == 8 and clip_name == "mixamo/Standing_Block_Idle":
		u = fposmod(anim_time / maxf(anim.length, 0.1), 1.0)
	elif in_hit or state == 10:
		var eff_var: String = _resolve_effective_hit_variant(hit_kind, true, state)
		# Read-only semantic telemetry (0% procedural bone override; real mocap drives Skeleton3D!)
		if hit_kind == "body_crumple" or eff_var == "hit_crumple":
			_tgt_spine.x = 0.62
		elif hit_kind == "kneel" or eff_var == "hit_kneel":
			_tgt_hips_y_offset = -0.34
			_tgt_th_l.x = -1.20
			_tgt_sn_r.x = 1.56
			out_leg_ik_l = LEG_NONE
			out_leg_ik_r = LEG_NONE
			out_leg_ik_w = 0.0
		if clip_name == "mixamo/Dying":
			out_leg_ik_w = 0.0
			if hp < 0.24:
				u = lerpf(0.38, 0.56, hp / 0.24)
			elif hp < 0.76:
				u = lerpf(0.56, 0.60, (hp - 0.24) / 0.52)
			else:
				u = lerpf(0.60, 0.40, smoothstep(0.76, 1.0, hp))
		elif clip_name == "mixamo/Standing_Block_React_Large":
			u = lerpf(0.08, 0.86, hp)
		elif clip_name == "mixamo/Standing_React_Small_From_Front":
			u = lerpf(0.06, 0.88, hp)
		elif clip_name == "mixamo/Hit_On_Side_Of_Head":
			u = lerpf(0.06, 0.88, hp)
		elif clip_name == "mixamo/Big_Hit_To_Head":
			u = lerpf(0.06, 0.88, hp)
		elif clip_name == "mixamo/Hit_On_Back_Of_Head":
			u = lerpf(0.06, 0.88, hp)
		elif clip_name == "mixamo/Standing_React_Large_From_Back":
			u = lerpf(0.08, 0.88, hp)
		elif clip_name == "mixamo/Standing_React_Large_From_Left" or clip_name == "mixamo/Standing_React_Large_From_Right":
			u = lerpf(0.08, 0.88, hp)
		elif clip_name == "mixamo/Hit_On_Side_Of_Body" or clip_name == "mixamo/Rib_Hit":
			u = lerpf(0.08, 0.88, hp)
		elif clip_name == "mixamo/Shoulder_Hit_And_Fall":
			out_leg_ik_w = 0.0
			u = lerpf(0.08, 0.76, hp)
		elif clip_name == "mixamo/Tripping":
			out_leg_ik_w = 0.0
			u = lerpf(0.18, 0.76, hp)
		elif clip_name == "mixamo/Stunned":
			u = fposmod(0.06 + (_mixamo_clip_elapsed * 0.95) / maxf(anim.length, 0.1), 1.0)
		elif clip_name == "mixamo/Dizzy_Idle":
			u = fposmod(_mixamo_clip_elapsed / maxf(anim.length, 0.1), 1.0)
		elif clip_name == "mixamo/Fall_Flat":
			out_leg_ik_w = 0.0
			if eff_var == "hit_downed_otg" or hit_kind == "hit_downed_otg":
				u = lerpf(0.36, 0.66, hp)
			else:
				u = lerpf(0.22, 0.50, clampf(hp / 0.45, 0.0, 1.0))
		elif (hit_kind == "body_crumple" or eff_var == "hit_crumple") and clip_name == "mixamo/Kidney_Hit":
			u = lerpf(0.22, 0.84, pow(hp, 0.75))
		elif (hit_kind == "body_crumple" or eff_var == "hit_crumple") and clip_name == "mixamo/Stomach_Hit":
			u = lerpf(0.14, 0.86, pow(hp, 0.75))
		elif hit_kind == "escape_backflip" and (clip_name == "mixamo_capoeira/macaco_side" or clip_name == "mixamo_capoeira/au"):
			u = lerpf(0.28, 0.80, hp)
		elif hit_kind == "escape_tech_stand":
			if clip_name == "mixamo/Kip_Up":
				u = lerpf(0.18, 0.96, hp)
			elif clip_name == "mixamo_action_adventure/falling_to_roll":
				u = lerpf(0.62, 0.98, hp)
			elif clip_name == "mixamo_action_adventure/cover_to_stand":
				u = lerpf(0.18, 0.96, hp)
			else:
				u = lerpf(0.56, 0.96, hp)
		elif hit_kind == "screw_spin":
			if clip_name == "mixamo_capoeira/au_to_role":
				u = lerpf(0.16, 0.58, hp)
			elif clip_name == "mixamo_capoeira/chapa_giratoria_2":
				u = lerpf(0.32, 0.86, hp)
			else:
				u = fposmod(0.10 + hp * 0.85, 1.0)
		elif clip_name == "mixamo/Sweep_Fall":
			out_leg_ik_w = 0.0
			u = lerpf(0.16, 0.82, hp)
		elif (hit_kind == "ground_bounce" or eff_var == "hit_bounce") and clip_name == "mixamo_action_adventure/hard_landing":
			out_leg_ik_w = 0.0
			u = lerpf(0.18, 0.74, hp)
		elif clip_name == "mixamo/Flying_Back_Death":
			out_leg_ik_w = 0.0
			if eff_var == "hit_air_juggle" or hit_kind in ["air_hit", "hit_air_juggle"]:
				u = lerpf(0.04, 0.22, clampf(hp / 0.55, 0.0, 1.0))
			else:
				u = lerpf(0.08, 0.72, hp)
		elif clip_name == "mixamo/Falling_Back_Death":
			u = lerpf(0.18, 0.88, hp)
		elif clip_name == "mixamo/Receive_Uppercut_To_The_Face":
			out_leg_ik_w = 0.0
			u = lerpf(0.10, 0.86, hp)
		elif clip_name == "mixamo/Standing_React_Large_From_Front":
			# Strictly dedicated to wall_splat slide-down (zero 3-way reuse!)
			u = lerpf(0.20, 0.74, hp)
		elif clip_name == "mixamo/Kidney_Hit":
			u = lerpf(0.18, 0.86, hp)
		elif hit_kind == "wall_splat" or eff_var == "hit_wall_splat":
			u = lerpf(0.22, 0.72, hp)
		elif (hit_kind == "knockback" or eff_var == "hit_knockback") and clip_name == "mixamo/Knocked_Down":
			u = lerpf(0.14, 0.56, hp)
		elif clip_name == "mixamo_action_adventure/falling_idle":
			out_leg_ik_w = 0.0
			u = fposmod(0.12 + hp * 0.82, 1.0)
		elif clip_name == "mixamo/Getting_Up":
			u = lerpf(0.56, 0.96, hp)
		elif clip_name == "mixamo/Kip_Up":
			u = lerpf(0.18, 0.96, hp)
		elif clip_name == "mixamo/Knocked_Down":
			u = lerpf(0.24, 0.86, hp)
		elif clip_name == "mixamo/Head_Hit":
			u = lerpf(0.08, 0.88, hp)
		elif clip_name == "mixamo/Hit_To_Body":
			u = lerpf(0.18, 0.88, hp)
		elif clip_name == "mixamo/Stomach_Hit":
			u = lerpf(0.10, 0.88, hp)
		else:
			u = hp
	elif state == 14:
		if clip_name == "mixamo/Kip_Up":
			u = lerpf(0.16, 0.96, hp if hp > 0.001 else clampf(_mixamo_clip_elapsed / 0.34, 0.0, 1.0))
		elif clip_name == "mixamo_action_adventure/falling_to_roll":
			u = lerpf(0.16, 0.96, hp if hp > 0.001 else clampf(_mixamo_clip_elapsed / 0.34, 0.0, 1.0))
		elif clip_name == "mixamo/Getting_Up":
			u = lerpf(0.56, 0.96, hp if hp > 0.001 else clampf(_mixamo_clip_elapsed / 0.36, 0.0, 1.0))
		else:
			u = hp
	elif clip_name == "mixamo/Fighting_Idle":
		u = fposmod(anim_time / maxf(anim.length, 0.1), 1.0)
		out_body_pos.y = 0.024
	elif clip_name == "mixamo/Bouncing_Fight_Idle":
		u = fposmod((anim_time * 1.06) / maxf(anim.length, 0.1), 1.0)
	elif clip_name in ["mixamo/Dizzy_Idle", "mixamo/Stunned", "mixamo/Standing_Block_Idle"]:
		u = fposmod(anim_time / maxf(anim.length, 0.1), 1.0)
	elif clip_name == "mixamo/Dodging_Back":
		u = clampf(0.10 + (_mixamo_clip_elapsed / 0.34) * 0.72, 0.10, 0.86)
	elif clip_name.begins_with("mixamo_action_adventure/"):
		match clip_name:
			"mixamo_action_adventure/idle", "mixamo_action_adventure/idle_2", "mixamo_action_adventure/idle_3":
				u = fposmod(anim_time / maxf(anim.length, 0.1), 1.0)
			"mixamo_action_adventure/walking":
				var walk_spd: float = clampf(maxf(move_speed_ratio, 0.45) * 1.35, 0.85, 1.45)
				u = fposmod((anim_time * walk_spd) / maxf(anim.length, 0.1), 1.0)
			"mixamo_action_adventure/running":
				var run_spd: float = 1.48 if (state == 2 or state == 5) else clampf(maxf(move_speed_ratio, 0.65) * 1.22, 0.95, 1.38)
				u = fposmod((anim_time * run_spd) / maxf(anim.length, 0.1), 1.0)
			"mixamo_action_adventure/falling_idle":
				u = fposmod((anim_time * 1.15) / maxf(anim.length, 0.1), 1.0)
			"mixamo_action_adventure/jumping_up":
				u = clampf(_mixamo_clip_elapsed / 0.22, 0.0, 0.99)
			"mixamo_action_adventure/run_to_stop":
				u = clampf(0.18 + (_mixamo_clip_elapsed / 0.35) * 0.72, 0.18, 0.92)
			"mixamo_action_adventure/hard_landing":
				u = clampf(0.14 + (_mixamo_clip_elapsed / 0.38) * 0.76, 0.14, 0.95)
			"mixamo_action_adventure/falling_to_roll":
				u = clampf(0.14 + (_mixamo_clip_elapsed / 0.42) * 0.82, 0.14, 0.96)
			_:
				u = fposmod(anim_time / maxf(anim.length, 0.1), 1.0)
	elif clip_name == "mixamo/Getting_Up":
		u = lerpf(0.56, 0.96, hp)
	elif clip_name == "mixamo/Kip_Up":
		u = lerpf(0.18, 0.96, hp)
	elif clip_name == "mixamo/Knocked_Down":
		u = lerpf(0.24, 0.86, hp)
	elif clip_name == "mixamo/Falling_Back_Death":
		u = lerpf(0.18, 0.88, hp)
	else:
		u = clampf(attack_progress, 0.0, 1.0)
	_anim_player.seek(clampf(u, 0.0, 0.999) * anim.length, true)
	_anim_player.advance(0.0)

static func _get_mocap_timing_window(clip_name: String) -> Vector4:
	# Returns Vector4(windup_start, windup_end, active_end, rec_end) calibrated per mocap clip family (MOT-04)
	var low := clip_name.to_lower()
	if "jab" in low:
		return Vector4(0.02, 0.14, 0.34, 0.94)
	if "cross" in low or "hook" in low or "punch" in low or "unarmed" in low:
		return Vector4(0.03, 0.20, 0.44, 0.94)
	if "kick" in low or "knee" in low:
		return Vector4(0.04, 0.24, 0.52, 0.95)
	if "sword" in low or "slash" in low or "slice" in low or "chop" in low or "stab" in low:
		return Vector4(0.04, 0.24, 0.50, 0.95)
	return Vector4(0.04, 0.22, 0.48, 0.95)

func _sync_mocap_attack_phase(clip_name: String, attack_phase: String, phase_progress: float, attack_progress: float) -> void:
	if _anim_player == null or not is_instance_valid(_anim_player) or clip_name == "":
		return
	var anim: Animation = _anim_player.get_animation(clip_name)
	if anim == null or anim.length <= 0.01:
		return
	var tw: Vector4 = _get_mocap_timing_window(clip_name)
	var pp: float = clampf(phase_progress, 0.0, 1.0)
	var u: float = clampf(attack_progress, 0.0, 1.0)
	if attack_phase == "windup":
		u = lerpf(tw.x, tw.y, pp)
	elif attack_phase == "active":
		var hit_snap: float = clampf(pp / 0.78, 0.0, 1.0)
		u = lerpf(tw.y + 0.02, tw.z, hit_snap)
	elif attack_phase == "recovery":
		var snap_u: float = _recovery_snap_u(pp, 0.16)
		u = lerpf(tw.z + 0.02, tw.w, snap_u)
	_anim_player.seek(u * anim.length, true)
	_anim_player.advance(0.0)

func evaluate(
	delta: float,
	anim_time: float,
	state: int,
	is_on_floor: bool,
	move_speed_ratio: float,
	attack_phase: String,
	attack_id: String,
	attack_progress: float,
	weapon_archetype: String,
	phase_progress: float,
	motion_style: String,
	hit_kind: String,
	hit_progress: float,
	hit_dir: Vector3,
	hit_intensity: float
) -> void:
	_reset_targets()
	out_body_pos = Vector3.ZERO
	out_body_rot = Vector3.ZERO
	out_body_scale = Vector3.ONE
	out_blend_speed = 18.0
	out_instant_snap = _snap_idle_next
	_snap_idle_next = false
	out_wrap_yaw_on_entry = false
	out_leg_ik_l = LEG_NONE
	out_leg_ik_r = LEG_NONE
	out_leg_ik_h_l = 0.0
	out_leg_ik_h_r = 0.0
	out_leg_ik_w = 0.0
	out_contact_fit = 0.0
	out_contact_fit_max = 0.6

	active_hit_prog_hint = clampf(hit_progress, 0.0, 1.0)
	var in_guard_recoil: bool = (state == 8 and (active_guard_recoil > 0.001 or active_hit_variant == "hit_guard_block" or hit_kind == "hit_guard_block"))
	var in_hit: bool = (hit_kind != "" and state != 4) or in_guard_recoil
	if not in_hit:
		_last_eval_hit_seq = -1
	var low_eval_style: String = motion_style.to_lower()
	var allow_mixamo_eval: bool = true
	if state == 4 and not in_hit:
		allow_mixamo_eval = is_mixamo_style(low_eval_style) or (body_morph_profile != "" and low_eval_style == "roundhouse_kick")
	elif state == 11 and not in_hit:
		allow_mixamo_eval = false
	elif state == 8 and low_eval_style == "guard_counter":
		allow_mixamo_eval = false
	var mixamo_clip: String = _get_active_mixamo_clip() if allow_mixamo_eval else ""
	if not allow_mixamo_eval and _anim_player != null and is_instance_valid(_anim_player) and is_mixamo_clip_name(str(_anim_player.current_animation)):
		_anim_player.stop()
		if _skeleton != null:
			_skeleton.reset_bone_poses()
	if mixamo_clip != "":
		# 2346 §3.2 + 1255_P0: 0% procedural bone/hips/yaw override & 0ms retrigger snap on hit_seq advance!
		var seq_retriggered: bool = in_hit and active_hit_seq > 0 and active_hit_seq != _last_eval_hit_seq
		if mixamo_clip != _last_mixamo_clip or seq_retriggered:
			_last_mixamo_clip = mixamo_clip
			if in_hit:
				_last_eval_hit_seq = active_hit_seq
			_mixamo_clip_elapsed = 0.0
			if _anim_player != null and is_instance_valid(_anim_player) and _anim_player.has_animation(mixamo_clip):
				_anim_player.play(mixamo_clip, 0.0, 0.001)
				_anim_player.seek(0.0, true)
		else:
			_mixamo_clip_elapsed += maxf(delta, 0.0)
		last_used_mixamo_clip = true
		last_used_mocap_clip = (not in_hit and state == 4)
		if _was_active_spin:
			out_wrap_yaw_on_entry = true
			_was_active_spin = false
		_cur_hips_y_offset = 0.0
		_hips_pos_dirty = false
		_w_hips = 0.0
		_w_spine = 0.0
		_w_head = 0.0
		_w_arm_l = 0.0
		_w_arm_r = 0.0
		_w_leg_l = 0.0
		_w_leg_r = 0.0
		if state == 4 and not in_hit:
			_last_attack_id = attack_id
			_last_attack_style = motion_style
			_last_phase = attack_phase
		out_instant_snap = true
		out_blend_speed = 32.0
		if stance_profile == "lol_lux":
			out_body_scale *= Vector3(0.92, 0.97, 0.94)
		_sync_mixamo_pose(
			mixamo_clip,
			state,
			attack_phase,
			phase_progress,
			attack_progress,
			in_hit,
			hit_kind,
			hit_progress,
			anim_time,
			move_speed_ratio
		)
		return
	if last_used_mixamo_clip and _skeleton != null:
		_skeleton.reset_bone_poses()
	last_used_mixamo_clip = false
	_last_mixamo_clip = ""
	_mixamo_clip_elapsed = 0.0

	if not in_hit and state != 4 and _hips_pos_dirty and _skeleton != null:
		_cur_hips_y_offset = 0.0
		var hips_reset_idx: int = _bone_idx[BoneSlot.HIPS]
		if hips_reset_idx >= 0:
			_skeleton.set_bone_pose_position(hips_reset_idx, _local_rest_pos[BoneSlot.HIPS])
		_hips_pos_dirty = false

	var is_procedural_sig: bool = (state == 4 and (body_morph_profile != "" or motion_style in PROCEDURAL_SIGNATURE_STYLES))
	var mocap_clip: String = "" if (is_procedural_sig or state == 11 or not is_on_floor) else _get_active_mocap_clip()
	last_used_mocap_clip = (not in_hit and mocap_clip != "" and state == 4)
	if last_used_mocap_clip:
		if _was_active_spin:
			out_wrap_yaw_on_entry = true
			_was_active_spin = false
		_last_attack_id = attack_id
		_last_attack_style = motion_style
		_last_phase = attack_phase
		_sync_mocap_attack_phase(mocap_clip, attack_phase, phase_progress, attack_progress)
		var pp_m: float = clampf(phase_progress, 0.0, 1.0)
		if attack_phase == "windup":
			out_body_pos = Vector3(0.0, 0.0, lerpf(-0.04, -0.14, pp_m))
			out_body_rot = Vector3(lerpf(-0.04, -0.12, pp_m), lerpf(-0.14, -0.34, pp_m), 0.0)
			out_body_scale = Vector3(1.05, 0.96, 1.05)
			out_blend_speed = 28.0
		elif attack_phase == "active":
			var apex_hold: float = clampf(pp_m / 0.55, 0.0, 1.0)
			out_body_pos = Vector3(0.0, 0.0, lerpf(0.06, 0.24, apex_hold))
			out_body_rot = Vector3(0.12, lerpf(-0.14, 0.24, apex_hold), 0.0)
			out_body_scale = Vector3(0.96, 1.03, 1.10)
			out_blend_speed = 36.0
			out_instant_snap = true
		elif attack_phase == "recovery":
			var rec_u: float = _recovery_snap_u(pp_m, 0.16)
			if stance_profile == "op_shanks":
				# Regal Shanks follow-through & hip-sheathe composure before returning to ready pose
				out_body_pos = Vector3(0.0, 0.0, lerpf(0.20, 0.0, rec_u))
				out_body_rot = Vector3(lerpf(0.08, 0.0, rec_u), lerpf(-0.22, 0.0, rec_u), lerpf(-0.05, 0.0, rec_u))
			else:
				out_body_pos = Vector3(0.0, 0.0, lerpf(0.20, 0.0, rec_u))
				out_body_rot = Vector3(lerpf(0.10, 0.0, rec_u), lerpf(0.20, 0.0, rec_u), 0.0)
			out_blend_speed = 26.0 if rec_u > 0.01 else 18.0
		else:
			out_blend_speed = 24.0
		# Universal Mocap HIPS Yaw Stabilizer: cancels 85-135 deg sideways/backward root-yaw baked into CMU/UAL2 clips
		# so fighters ALWAYS strike & recover cleanly facing their opponent (except intentional 360-spin moves)!
		var hips_i_m: int = _bone_idx[BoneSlot.HIPS]
		if _skeleton != null and hips_i_m >= 0 and motion_style != "spin_slash_360":
			var h_fwd: Vector3 = _skeleton.get_bone_global_pose(hips_i_m).basis.z
			var clip_yaw: float = atan2(h_fwd.x, h_fwd.z)
			var max_allow_yaw: float = 0.34 # ~19.5 deg natural combat twist
			if absf(clip_yaw) > max_allow_yaw:
				var excess_yaw: float = clip_yaw - clampf(clip_yaw, -max_allow_yaw, max_allow_yaw)
				out_body_rot.y = clampf(out_body_rot.y - excess_yaw, -PI, PI)
		if stance_profile == "lol_lux":
			out_body_scale *= Vector3(0.92, 0.97, 0.94)
		return

	if in_hit:
		if _was_active_spin:
			out_wrap_yaw_on_entry = true
			_was_active_spin = false
		_eval_hit_reaction(hit_kind, hit_progress, hit_dir, hit_intensity, anim_time)
	elif state == 4:
		_eval_attack(
			anim_time,
			attack_phase,
			attack_id,
			attack_progress,
			weapon_archetype,
			phase_progress,
			motion_style
		)
	elif state == 6 or state == 7 or state == 12:
		var g_phase: String = "windup" if (state == 6 or state == 12) else "active"
		_eval_attack(anim_time, g_phase, attack_id, 0.5, weapon_archetype, 0.5, "grab_throw")
	else:
		if _was_active_spin:
			out_wrap_yaw_on_entry = true
			_was_active_spin = false
		_eval_locomotion_and_status(anim_time, state, is_on_floor, move_speed_ratio, weapon_archetype)

	# Smoothly advance internal procedural bone states (instant snap on first frame of active strike or hit!)
	if stance_profile == "lol_lux":
		out_body_scale *= Vector3(0.92, 0.97, 0.94)
	if not in_hit and mocap_clip != "":
		return
	var bone_blend: float = 0.90 if out_instant_snap else clampf(delta * out_blend_speed, 0.0, 1.0)
	_step_bone_state(bone_blend)
	_apply_bones_to_skeleton()

func _reset_targets() -> void:
	_tgt_hips_y_offset = 0.0
	_tgt_hips = Vector3.ZERO
	_tgt_spine = Vector3.ZERO
	_tgt_head = Vector3.ZERO
	_tgt_sh_l = Vector3.ZERO
	_tgt_ua_l = Vector3.ZERO
	_tgt_fa_l = Vector3.ZERO
	_tgt_hand_l = Vector3.ZERO
	_tgt_sh_r = Vector3.ZERO
	_tgt_ua_r = Vector3.ZERO
	_tgt_fa_r = Vector3.ZERO
	_tgt_hand_r = Vector3.ZERO
	_tgt_th_l = Vector3.ZERO
	_tgt_sn_l = Vector3.ZERO
	_tgt_ft_l = Vector3.ZERO
	_tgt_th_r = Vector3.ZERO
	_tgt_sn_r = Vector3.ZERO
	_tgt_ft_r = Vector3.ZERO

	_tw_hips = 0.0
	_tw_spine = 0.0
	_tw_head = 0.0
	_tw_arm_l = 0.0
	_tw_arm_r = 0.0
	_tw_leg_l = 0.0
	_tw_leg_r = 0.0

func _eval_locomotion_and_status(
	t: float,
	state: int,
	is_on_floor: bool,
	move_speed_ratio: float,
	weapon_archetype: String
) -> void:
	out_blend_speed = 16.0
	match state:
		0: # IDLE — Naruto Storm / One Piece PW4 low-CoG asymmetric S-curve combat stances
			if not is_on_floor:
				# Crisp unmistakable mid-air jump tuck pose (Lost Saga / GetAmped readability!)
				out_body_rot = Vector3(0.18, 0.0, 0.0)
				out_body_scale = Vector3(0.95, 1.07, 0.95)
				_tgt_spine = Vector3(0.18, 0.0, 0.0)
				_tgt_ua_r = Vector3(0.0, 0.42, -0.52)
				_tgt_fa_r = Vector3(0.0, 1.25, 0.0)
				_tgt_ua_l = Vector3(0.0, -0.42, 0.52)
				_tgt_fa_l = Vector3(0.0, -1.25, 0.0)
				_tgt_th_l = Vector3(-1.05, 0.0, 0.14)
				_tgt_sn_l = Vector3(1.62, 0.0, 0.0)
				_tgt_th_r = Vector3(-0.62, 0.0, -0.14)
				_tgt_sn_r = Vector3(1.18, 0.0, 0.0)
				_tw_spine = 0.72
				_tw_arm_r = 0.78
				_tw_arm_l = 0.78
				_tw_leg_l = 0.92
				_tw_leg_r = 0.86
			else:
				_eval_combat_idle_stance(t, weapon_archetype)
		1: # MOVE
			if not is_on_floor:
				out_body_rot = Vector3(0.22, 0.0, 0.0)
				out_body_scale = Vector3(0.95, 1.07, 0.95)
				_tgt_spine = Vector3(0.20, 0.0, 0.0)
				_tgt_ua_r = Vector3(0.0, 0.36, -0.45)
				_tgt_fa_r = Vector3(0.0, 1.18, 0.0)
				_tgt_ua_l = Vector3(0.0, -0.36, 0.45)
				_tgt_fa_l = Vector3(0.0, -1.18, 0.0)
				_tgt_th_l = Vector3(-1.08, 0.0, 0.14)
				_tgt_sn_l = Vector3(1.65, 0.0, 0.0)
				_tgt_th_r = Vector3(-0.58, 0.0, -0.14)
				_tgt_sn_r = Vector3(1.15, 0.0, 0.0)
				_tw_spine = 0.72
				_tw_arm_r = 0.76
				_tw_arm_l = 0.76
				_tw_leg_l = 0.92
				_tw_leg_r = 0.86
			else:
				var spd_c: float = clampf(move_speed_ratio, 0.0, 1.35)
				out_body_rot.x = spd_c * 0.14
				out_body_pos.y = absf(sin(t * 11.5)) * 0.03 * spd_c
		2, 5: # DASH / CHASE_DASH
			out_body_rot.x = 0.30
			out_body_scale = Vector3(0.95, 0.98, 1.09)
			_tgt_spine = Vector3(0.24, 0.0, 0.0)
			_tgt_head = Vector3(-0.24, 0.0, 0.0)
			_tw_spine = 0.55
			_tw_head = 0.65
			if weapon_archetype in SWORD_ARCHETYPES:
				_tgt_ua_r = Vector3(0.10, -0.85, 0.85)
				_tgt_fa_r = Vector3(0.0, 0.25, 0.0)
				_tw_arm_r = 0.65
		3: # BRAKE
			out_body_pos.y = -0.09
			out_body_rot.x = -0.22
			_tgt_spine = Vector3(-0.20, 0.0, 0.0)
			_tw_spine = 0.55
		8: # GUARD
			out_body_pos.y = -0.10
			out_body_rot.x = 0.10
			out_body_scale = Vector3(1.05, 0.94, 1.05)
			_tgt_spine = Vector3(0.18, 0.0, 0.0)
			_tgt_ua_r = Vector3(0.0, 1.12, 0.48)
			_tgt_fa_r = Vector3(0.0, 1.68, -0.35)
			_tgt_ua_l = Vector3(0.0, -1.12, -0.48)
			_tgt_fa_l = Vector3(0.0, -1.68, 0.35)
			_tw_spine = 0.70
			_tw_arm_r = 0.92
			_tw_arm_l = 0.92
		9: # STUNNED fallback when hit timer has elapsed (feet planted upright — NEVER falls backward!)
			var wobble: float = sin(t * 24.0) * 0.08
			out_body_rot = Vector3(0.0, 0.0, wobble * 0.45)
			_tgt_spine = Vector3(-0.14, 0.0, wobble * 0.85)
			_tgt_head = Vector3(-0.20, wobble * 0.7, 0.0)
			_tw_spine = 0.65
			_tw_head = 0.75
		10: # DOWNED fallback: lying supine cleanly ON TOP of arena floor (never underground!)
			out_body_pos = Vector3(0.0, 0.04, 0.0)
			out_body_rot = Vector3(-1.26, 0.0, 0.0)
			_tgt_ua_r = Vector3(0.0, 0.15, 0.70)
			_tgt_ua_l = Vector3(0.0, -0.15, -0.70)
			_tgt_th_l = Vector3(-0.14, 0.0, 0.12)
			_tgt_sn_l = Vector3(0.28, 0.0, 0.0)
			_tgt_th_r = Vector3(-0.14, 0.0, -0.12)
			_tgt_sn_r = Vector3(0.28, 0.0, 0.0)
			_tw_arm_r = 0.60
			_tw_arm_l = 0.60
			_tw_leg_l = 0.65
			_tw_leg_r = 0.65
		11: # CHARGING (Lost Saga D꾹 — unmistakable per-body windup telegraph!)
			var vib: float = sin(t * 46.0) * 0.032
			if body_morph_profile == "body_heavy":
				# Savage Berserker D꾹: BOTH massive arms hoisted sky-high overhead, sturdy planted stance (no torpedo belly tilt)!
				out_body_pos = Vector3(vib, 0.02 + absf(sin(t * 14.0)) * 0.02, -0.06)
				out_body_rot = Vector3(-0.08, 0.0, vib * 0.6)
				out_body_scale = Vector3(1.08, 0.98, 1.08)
				_tgt_hips = Vector3(-0.06, 0.0, 0.0)
				_tgt_spine = Vector3(-0.18, 0.0, 0.0)
				_tgt_head = Vector3(0.14, 0.0, 0.0)
				_tgt_sh_r = Vector3(0.0, -0.10, -0.36)
				_tgt_ua_r = Vector3(0.0, 0.24, -1.72)
				_tgt_fa_r = Vector3(0.0, 0.58, -0.20)
				if weapon_archetype in SWORD_ARCHETYPES:
					_tgt_hand_r = Vector3(-0.42, 0.0, 0.0)
				_tgt_sh_l = Vector3(0.0, 0.10, 0.36)
				_tgt_ua_l = Vector3(0.0, -0.24, 1.72)
				_tgt_fa_l = Vector3(0.0, -0.58, 0.20)
				_tgt_th_l = Vector3(-0.46, 0.0, 0.20)
				_tgt_sn_l = Vector3(0.84, 0.0, 0.0)
				_tgt_ft_l = Vector3(-0.32, 0.0, 0.0)
				_tgt_th_r = Vector3(-0.36, 0.0, -0.20)
				_tgt_sn_r = Vector3(0.70, 0.0, 0.0)
				_tgt_ft_r = Vector3(-0.28, 0.0, 0.0)
				_tw_hips = 0.92
				_tw_spine = 0.98
				_tw_head = 0.92
				_tw_arm_r = 0.99
				_tw_arm_l = 0.99
				_tw_leg_l = 0.88
				_tw_leg_r = 0.88
			elif body_morph_profile == "body_balanced":
				# UFC Balanced D꾹: Right hammer-arm hoisted high overhead, left hand aimed at floor — screams Ground-Bounce Slam!
				out_body_pos = Vector3(vib * 0.8, 0.01, -0.06)
				out_body_rot = Vector3(-0.14, -0.24, 0.0)
				out_body_scale = Vector3(1.06, 0.96, 1.06)
				_tgt_hips = Vector3(-0.08, -0.22, 0.0)
				_tgt_spine = Vector3(-0.28, -0.34, 0.0)
				_tgt_head = Vector3(0.14, 0.44, 0.0)
				_tgt_sh_r = Vector3(0.0, -0.08, -0.34)
				_tgt_ua_r = Vector3(0.0, 0.28, -1.62)
				_tgt_fa_r = Vector3(0.0, 0.42, -0.18)
				_tgt_ua_l = Vector3(0.0, -1.18, -0.38)
				_tgt_fa_l = Vector3(0.0, -0.45, 0.0)
				_tgt_th_l = Vector3(-0.44, 0.0, 0.14)
				_tgt_sn_l = Vector3(0.80, 0.0, 0.0)
				_tgt_th_r = Vector3(0.24, 0.0, -0.14)
				_tgt_sn_r = Vector3(0.46, 0.0, 0.0)
				_tw_hips = 0.88
				_tw_spine = 0.96
				_tw_head = 0.90
				_tw_arm_r = 0.98
				_tw_arm_l = 0.92
				_tw_leg_l = 0.84
				_tw_leg_r = 0.84
			elif body_morph_profile == "body_agile":
				# Agile D꾹: Deep spring-loaded crouch coil with right kick-leg cocked — screams Aqua Rising Launch!
				out_body_pos = Vector3(vib * 0.6, -0.12, -0.08)
				out_body_rot = Vector3(0.22, -0.32, 0.0)
				out_body_scale = Vector3(1.12, 0.84, 1.10)
				_tgt_hips = Vector3(0.22, -0.28, 0.0)
				_tgt_spine = Vector3(0.40, -0.44, 0.0)
				_tgt_head = Vector3(-0.34, 0.56, 0.0)
				_tgt_ua_r = Vector3(0.0, -0.32, 0.98)
				_tgt_fa_r = Vector3(0.0, 1.55, 0.0)
				_tgt_ua_l = Vector3(0.0, -1.12, -0.42)
				_tgt_fa_l = Vector3(0.0, -1.45, 0.0)
				_tgt_th_l = Vector3(-0.82, 0.0, 0.14)
				_tgt_sn_l = Vector3(1.48, 0.0, 0.0)
				_tgt_ft_l = Vector3(-0.56, 0.0, 0.0)
				_tgt_th_r = Vector3(-0.68, 0.0, -0.18)
				_tgt_sn_r = Vector3(1.38, 0.0, 0.0)
				_tgt_ft_r = Vector3(-0.48, 0.0, 0.0)
				_tw_hips = 0.92
				_tw_spine = 0.96
				_tw_head = 0.92
				_tw_arm_r = 0.94
				_tw_arm_l = 0.94
				_tw_leg_l = 0.94
				_tw_leg_r = 0.94
			else:
				out_body_pos = Vector3(vib, -0.14, 0.0)
				out_body_rot.x = 0.16
				out_body_scale = Vector3(1.08, 0.89, 1.08)
				_tgt_spine = Vector3(0.22, -0.35, 0.0)
				_tgt_ua_r = Vector3(0.0, -0.35, 0.85)
				_tgt_fa_r = Vector3(0.0, 1.55, 0.0)
				_tgt_ua_l = Vector3(0.0, -0.95, -0.55)
				_tgt_fa_l = Vector3(0.0, -1.35, 0.0)
				_tgt_th_l = Vector3(-0.48, 0.0, 0.14)
				_tgt_sn_l = Vector3(0.88, 0.0, 0.0)
				_tgt_th_r = Vector3(-0.48, 0.0, -0.14)
				_tgt_sn_r = Vector3(0.88, 0.0, 0.0)
				_tw_spine = 0.85
				_tw_arm_r = 0.90
				_tw_arm_l = 0.90
				_tw_leg_l = 0.75
				_tw_leg_r = 0.75
		14: # WAKEUP_ROLL
			out_body_pos.y = -0.16
			out_body_scale = Vector3(1.06, 0.86, 1.06)
		15: # AIMING
			out_body_pos.y = -0.06
			out_body_rot.x = 0.10
			_tgt_spine = Vector3(0.12, 0.34, 0.0)
			_tgt_head = Vector3(-0.08, -0.30, 0.0)
			_tgt_ua_r = Vector3(0.0, 1.48, 0.08)
			_tgt_fa_r = Vector3(0.0, 0.20, 0.0)
			_tgt_ua_l = Vector3(0.0, -0.95, -0.55)
			_tgt_fa_l = Vector3(0.0, -1.45, 0.0)
			_tw_spine = 0.72
			_tw_head = 0.75
			_tw_arm_r = 0.88
			_tw_arm_l = 0.72

func _resolve_idle_stance_profile() -> String:
	if stance_profile != "":
		return stance_profile
	if _acc_head_attach == null or not is_instance_valid(_acc_head_attach) or not _acc_head_attach.visible:
		return ""
	var cnt: int = mini(_acc_head_attach.get_child_count(), 2)
	for i in cnt:
		var cname: StringName = _acc_head_attach.get_child(i).name
		if cname == &"LuffyStrawHat":
			return "op_luffy"
		if cname == &"ZoroBandana":
			return "op_zoro"
		if cname == &"AceCowboyHat":
			return "op_ace"
		if cname == &"AokijiCurlyHair":
			return "op_aokiji"
		if cname == &"NarutoSageHair":
			return "naruto_naruto"
		if cname == &"SasukeUchihaHair":
			return "naruto_sasuke"
	return ""

func _eval_combat_idle_stance(t: float, weapon_archetype: String) -> void:
	var br: float = sin(t * 3.1)
	var br_sub: float = sin(t * 3.1 + 0.7)
	out_blend_speed = 12.0

	match _resolve_idle_stance_profile():
		"lol_zed":
			# Naruto Storm Shinobi Assassin Crouch: low CoG, sharp S-curve twist, claws tucked in silhouette
			out_body_pos = Vector3(0.0, -0.004 + br * 0.006, 0.0)
			out_body_rot = Vector3(0.08, 0.0, 0.0)
			_tgt_hips = Vector3(0.06, -0.22, 0.0)
			_tgt_spine = Vector3(0.22 + br * 0.025, -0.34, 0.0)
			_tgt_head = Vector3(-0.22, 0.50, 0.0)
			# Lead left arm (+X) raised across chest guard; rear right arm (-X) coiled low & back
			_tgt_sh_l = Vector3(0.0, -0.08, 0.06)
			_tgt_ua_l = Vector3(0.15, -0.96, -0.82 + br_sub * 0.03)
			_tgt_fa_l = Vector3(0.0, -1.62, 0.0)
			_tgt_hand_l = Vector3(0.12, -0.22, -0.15)
			_tgt_sh_r = Vector3(0.0, -0.10, -0.05)
			_tgt_ua_r = Vector3(0.28, -0.52, 0.98 - br_sub * 0.03)
			_tgt_fa_r = Vector3(0.0, 0.72, 0.0)
			_tgt_hand_r = Vector3(-0.14, 0.14, 0.12)
			# Staggered shinobi wide stance with boots grounded at y=0
			_tgt_th_l = Vector3(-0.32, 0.14, 0.12)
			_tgt_sn_l = Vector3(0.52, 0.0, 0.0)
			_tgt_ft_l = Vector3(-0.18, 0.0, 0.0)
			_tgt_th_r = Vector3(0.20, -0.28, -0.14)
			_tgt_sn_r = Vector3(0.34, 0.0, 0.0)
			_tgt_ft_r = Vector3(-0.16, 0.0, 0.0)
			_tw_hips = 0.88
			_tw_spine = 0.92
			_tw_head = 0.92
			_tw_arm_l = 0.96
			_tw_arm_r = 0.96
			_tw_leg_l = 0.90
			_tw_leg_r = 0.90

		"lol_leesin":
			# Naruto Might Guy / Rock Lee Dragon Fist Kung-Fu Stance: lead crane/tiger check, rear fist chambered
			out_body_pos = Vector3(0.0, -0.005 + br * 0.006, 0.0)
			_tgt_hips = Vector3(0.03, 0.24, 0.0)
			_tgt_spine = Vector3(0.09 + br * 0.02, 0.34, 0.0)
			_tgt_head = Vector3(-0.08, -0.52, 0.0)
			# Lead left arm (+X) extended forward in poised martial guard
			_tgt_sh_l = Vector3(0.0, -0.12, 0.04)
			_tgt_ua_l = Vector3(0.0, -1.04, -0.62 + br_sub * 0.03)
			_tgt_fa_l = Vector3(0.0, -0.92, 0.0)
			# Rear right fist (-X) cocked firmly near ribs/chest
			_tgt_sh_r = Vector3(0.0, -0.12, -0.05)
			_tgt_ua_r = Vector3(0.0, 0.36, 0.96 - br_sub * 0.03)
			_tgt_fa_r = Vector3(0.0, 1.88, 0.0)
			# Wide athletic kung-fu bow-horse stance with boots grounded at y=0
			_tgt_th_l = Vector3(-0.30, 0.16, 0.12)
			_tgt_sn_l = Vector3(0.48, 0.0, 0.0)
			_tgt_ft_l = Vector3(-0.16, 0.0, 0.0)
			_tgt_th_r = Vector3(0.20, -0.30, -0.14)
			_tgt_sn_r = Vector3(0.32, 0.0, 0.0)
			_tgt_ft_r = Vector3(-0.16, 0.0, 0.0)
			_tw_hips = 0.88
			_tw_spine = 0.90
			_tw_head = 0.90
			_tw_arm_l = 0.95
			_tw_arm_r = 0.95
			_tw_leg_l = 0.90
			_tw_leg_r = 0.90

		"lol_yasuo":
			# One Piece Zoro / Iaido Ronin Wind Stance: left-lead coil so katana sweeps behind right hip cleanly inside own silhouette!
			out_body_pos = Vector3(0.0, 0.0 + br * 0.005, 0.0)
			_tgt_hips = Vector3(0.03, 0.24, 0.0)
			_tgt_spine = Vector3(0.11 + br * 0.02, 0.30, 0.0)
			_tgt_head = Vector3(-0.09, -0.46, 0.0)
			# Right sword arm (-X) drawn back-low at hip (-Z) pointing blade back-down cleanly behind own stance
			_tgt_sh_r = Vector3(0.0, -0.14, -0.06)
			_tgt_ua_r = Vector3(0.24, -0.58, 0.96 + br_sub * 0.025)
			_tgt_fa_r = Vector3(0.0, 0.72, 0.0)
			_tgt_hand_r = Vector3(0.28, -0.18, 0.10)
			# Left forearm (+X) raised diagonally in front as wind-guard poise
			_tgt_sh_l = Vector3(0.0, -0.08, 0.05)
			_tgt_ua_l = Vector3(0.0, -0.98, -0.72 - br_sub * 0.025)
			_tgt_fa_l = Vector3(0.0, -1.35, 0.0)
			# Poised staggered ronin stance with boots grounded at y=0
			_tgt_th_l = Vector3(-0.28, 0.14, 0.10)
			_tgt_sn_l = Vector3(0.44, 0.0, 0.0)
			_tgt_ft_l = Vector3(-0.15, 0.0, 0.0)
			_tgt_th_r = Vector3(0.18, -0.26, -0.12)
			_tgt_sn_r = Vector3(0.30, 0.0, 0.0)
			_tgt_ft_r = Vector3(-0.15, 0.0, 0.0)
			_tw_hips = 0.88
			_tw_spine = 0.90
			_tw_head = 0.90
			_tw_arm_l = 0.94
			_tw_arm_r = 0.96
			_tw_leg_l = 0.90
			_tw_leg_r = 0.90

		"lol_lux":
			# Demacian Light-Mage Heroine Stance: upright poise, staff held at graceful ~28-deg forward diagonal
			out_body_pos = Vector3(0.0, 0.0 + br * 0.005, 0.0)
			_tgt_hips = Vector3(0.0, 0.18, 0.0)
			_tgt_spine = Vector3(0.02 + br * 0.015, 0.18, 0.0)
			_tgt_head = Vector3(-0.02, -0.32, 0.0)
			# Right arm (-X) holds Demacian Staff tilted forward-outward so crystal glows neatly beside shoulder
			_tgt_sh_r = Vector3(0.0, 0.08, -0.04)
			_tgt_ua_r = Vector3(-0.14, 0.68, 0.72 + br_sub * 0.02)
			_tgt_fa_r = Vector3(0.0, 1.18, 0.0)
			_tgt_hand_r = Vector3(-0.42, 0.08, -0.18)
			# Left hand poised gracefully near chest/waist
			_tgt_sh_l = Vector3(0.0, -0.04, 0.04)
			_tgt_ua_l = Vector3(0.0, -0.62, -0.96 - br_sub * 0.02)
			_tgt_fa_l = Vector3(0.0, -1.42, 0.0)
			# Graceful staggered mage stance (zero wide frog squat, soles grounded!)
			_tgt_th_l = Vector3(-0.14, 0.08, 0.06)
			_tgt_sn_l = Vector3(0.22, 0.0, 0.0)
			_tgt_ft_l = Vector3(-0.08, 0.0, 0.0)
			_tgt_th_r = Vector3(0.10, -0.18, -0.08)
			_tgt_sn_r = Vector3(0.16, 0.0, 0.0)
			_tgt_ft_r = Vector3(-0.08, 0.0, 0.0)
			_tw_hips = 0.86
			_tw_spine = 0.88
			_tw_head = 0.90
			_tw_arm_l = 0.92
			_tw_arm_r = 0.96
			_tw_leg_l = 0.90
			_tw_leg_r = 0.90

		"op_luffy":
			# One Piece Gear 2 Pirate Captain Crouch: agile forward lean, rear right fist chambered, lead left check
			out_body_pos = Vector3(0.0, -0.008 + br * 0.006, 0.0)
			out_body_rot = Vector3(0.06, 0.0, 0.0)
			_tgt_hips = Vector3(0.06, -0.22, 0.0)
			_tgt_spine = Vector3(0.22 + br * 0.025, -0.28, 0.0)
			_tgt_head = Vector3(-0.24, 0.48, 0.0)
			_tgt_sh_r = Vector3(0.0, -0.08, -0.04)
			_tgt_ua_r = Vector3(0.14, -0.28, 1.02 - br_sub * 0.03)
			_tgt_fa_r = Vector3(0.0, 1.45, 0.0)
			_tgt_sh_l = Vector3(0.0, -0.10, 0.05)
			_tgt_ua_l = Vector3(0.0, -1.08, -0.74 + br_sub * 0.03)
			_tgt_fa_l = Vector3(0.0, -0.72, 0.0)
			_tgt_th_l = Vector3(-0.34, 0.14, 0.12)
			_tgt_sn_l = Vector3(0.54, 0.0, 0.0)
			_tgt_ft_l = Vector3(-0.22, 0.0, 0.0)
			_tgt_th_r = Vector3(0.20, -0.26, -0.14)
			_tgt_sn_r = Vector3(0.34, 0.0, 0.0)
			_tgt_ft_r = Vector3(-0.48, 0.0, 0.0)
			_tw_hips = 0.88
			_tw_spine = 0.92
			_tw_head = 0.92
			_tw_arm_l = 0.95
			_tw_arm_r = 0.95
			_tw_leg_l = 0.90
			_tw_leg_r = 0.90

		"op_zoro":
			# Santoryu 3-Sword Style Stance: left-lead coil, Enma swept cleanly back-right, Kitetsu poised forward-left
			out_body_pos = Vector3(0.0, -0.002 + br * 0.005, 0.0)
			_tgt_hips = Vector3(0.04, 0.26, 0.0)
			_tgt_spine = Vector3(0.12 + br * 0.02, 0.34, 0.0)
			_tgt_head = Vector3(-0.10, -0.56, 0.0)
			_tgt_sh_r = Vector3(0.0, -0.14, -0.05)
			_tgt_ua_r = Vector3(0.26, -0.74, 0.90 + br_sub * 0.02)
			_tgt_fa_r = Vector3(0.0, 0.42, 0.0)
			_tgt_hand_r = Vector3(0.14, -0.34, -0.10)
			_tgt_sh_l = Vector3(0.0, -0.10, 0.04)
			_tgt_ua_l = Vector3(0.04, -0.96, -0.82 - br_sub * 0.02)
			_tgt_fa_l = Vector3(0.0, -0.62, 0.0)
			_tgt_hand_l = Vector3(-0.18, 0.18, -0.12)
			_tgt_th_l = Vector3(-0.30, 0.14, 0.11)
			_tgt_sn_l = Vector3(0.48, 0.0, 0.0)
			_tgt_ft_l = Vector3(-0.16, 0.0, 0.0)
			_tgt_th_r = Vector3(0.18, -0.26, -0.12)
			_tgt_sn_r = Vector3(0.30, 0.0, 0.0)
			_tgt_ft_r = Vector3(-0.14, 0.0, 0.0)
			_tw_hips = 0.88
			_tw_spine = 0.90
			_tw_head = 0.92
			_tw_arm_l = 0.95
			_tw_arm_r = 0.96
			_tw_leg_l = 0.90
			_tw_leg_r = 0.90

		"op_ace":
			# Fire Fist Swagger Flame Guard: relaxed asymmetrical chest lean, left flame palm forward check, right Hiken cocked low
			out_body_pos = Vector3(0.0, -0.002 + br * 0.005, 0.0)
			_tgt_hips = Vector3(0.02, -0.20, 0.0)
			_tgt_spine = Vector3(0.05 + br * 0.02, -0.24, -0.04)
			_tgt_head = Vector3(-0.04, 0.42, 0.03)
			_tgt_sh_l = Vector3(0.0, -0.10, 0.04)
			_tgt_ua_l = Vector3(0.0, -1.06, -0.62 + br_sub * 0.025)
			_tgt_fa_l = Vector3(0.0, -1.02, 0.0)
			_tgt_sh_r = Vector3(0.0, -0.08, -0.04)
			_tgt_ua_r = Vector3(0.08, -0.14, 1.04 - br_sub * 0.025)
			_tgt_fa_r = Vector3(0.0, 1.38, 0.0)
			_tgt_th_l = Vector3(-0.22, 0.12, 0.10)
			_tgt_sn_l = Vector3(0.36, 0.0, 0.0)
			_tgt_ft_l = Vector3(-0.13, 0.0, 0.0)
			_tgt_th_r = Vector3(0.14, -0.20, -0.11)
			_tgt_sn_r = Vector3(0.24, 0.0, 0.0)
			_tgt_ft_r = Vector3(-0.12, 0.0, 0.0)
			_tw_hips = 0.86
			_tw_spine = 0.88
			_tw_head = 0.90
			_tw_arm_l = 0.94
			_tw_arm_r = 0.94
			_tw_leg_l = 0.88
			_tw_leg_r = 0.88

		"op_aokiji":
			# Admiral Kuzan Lazy-Cool Stance: tall slouched lean, Ice Saber relaxed low-diagonal beside right leg, left frost poise
			out_body_pos = Vector3(0.0, 0.0 + br * 0.004, 0.0)
			_tgt_hips = Vector3(0.0, 0.20, 0.0)
			_tgt_spine = Vector3(-0.03 + br * 0.015, 0.22, 0.05)
			_tgt_head = Vector3(0.04, -0.40, -0.03)
			_tgt_sh_r = Vector3(0.0, 0.04, -0.04)
			_tgt_ua_r = Vector3(0.14, 0.18, 1.04 + br_sub * 0.02)
			_tgt_fa_r = Vector3(0.0, 0.58, 0.0)
			_tgt_hand_r = Vector3(-0.22, -0.24, 0.10)
			_tgt_sh_l = Vector3(0.0, -0.04, 0.04)
			_tgt_ua_l = Vector3(0.0, -0.48, -0.96 - br_sub * 0.02)
			_tgt_fa_l = Vector3(0.0, -1.62, 0.0)
			_tgt_th_l = Vector3(-0.16, 0.08, 0.08)
			_tgt_sn_l = Vector3(0.26, 0.0, 0.0)
			_tgt_ft_l = Vector3(-0.10, 0.0, 0.0)
			_tgt_th_r = Vector3(0.12, -0.18, -0.09)
			_tgt_sn_r = Vector3(0.18, 0.0, 0.0)
			_tgt_ft_r = Vector3(-0.09, 0.0, 0.0)
			_tw_hips = 0.86
			_tw_spine = 0.88
			_tw_head = 0.90
			_tw_arm_l = 0.92
			_tw_arm_r = 0.95
			_tw_leg_l = 0.88
			_tw_leg_r = 0.88

		"naruto_naruto":
			# Shippuden Rasengan-Charge Shinobi Crouch: forward CoG lunge, Rasengan clear at right hip, left arm forward check
			out_body_pos = Vector3(0.0, -0.008 + br * 0.006, 0.0)
			_tgt_hips = Vector3(0.06, -0.24, 0.0)
			_tgt_spine = Vector3(0.22 + br * 0.025, -0.32, 0.0)
			_tgt_head = Vector3(-0.22, 0.52, 0.0)
			_tgt_sh_r = Vector3(0.0, 0.06, -0.04)
			_tgt_ua_r = Vector3(0.12, 0.52, 0.88 - br_sub * 0.025)
			_tgt_fa_r = Vector3(0.0, 1.24, 0.0)
			_tgt_hand_r = Vector3(0.0, -0.15, 0.0)
			_tgt_sh_l = Vector3(0.0, -0.10, 0.05)
			_tgt_ua_l = Vector3(0.0, -1.04, -0.70 + br_sub * 0.025)
			_tgt_fa_l = Vector3(0.0, -0.78, 0.0)
			_tgt_th_l = Vector3(-0.34, 0.14, 0.12)
			_tgt_sn_l = Vector3(0.54, 0.0, 0.0)
			_tgt_ft_l = Vector3(-0.18, 0.0, 0.0)
			_tgt_th_r = Vector3(0.22, -0.28, -0.14)
			_tgt_sn_r = Vector3(0.36, 0.0, 0.0)
			_tgt_ft_r = Vector3(-0.16, 0.0, 0.0)
			_tw_hips = 0.88
			_tw_spine = 0.92
			_tw_head = 0.92
			_tw_arm_l = 0.95
			_tw_arm_r = 0.96
			_tw_leg_l = 0.90
			_tw_leg_r = 0.90

		"naruto_sasuke":
			# Shippuden Uchiha Reverse/Low Kusanagi & Chidori Predator Poise: Kusanagi swept back low, Chidori dropped beside knee
			out_body_pos = Vector3(0.0, -0.003 + br * 0.005, 0.0)
			_tgt_hips = Vector3(0.04, 0.28, 0.0)
			_tgt_spine = Vector3(0.14 + br * 0.02, 0.34, 0.0)
			_tgt_head = Vector3(-0.14, -0.58, 0.0)
			_tgt_sh_r = Vector3(0.0, -0.14, -0.05)
			_tgt_ua_r = Vector3(0.24, -0.52, 0.98 + br_sub * 0.02)
			_tgt_fa_r = Vector3(0.0, 0.58, 0.0)
			_tgt_hand_r = Vector3(0.32, -0.22, 0.10)
			_tgt_sh_l = Vector3(0.0, -0.08, 0.04)
			_tgt_ua_l = Vector3(0.12, -0.82, -0.96 - br_sub * 0.02)
			_tgt_fa_l = Vector3(0.0, -0.62, 0.0)
			_tgt_th_l = Vector3(-0.30, 0.14, 0.11)
			_tgt_sn_l = Vector3(0.46, 0.0, 0.0)
			_tgt_ft_l = Vector3(-0.15, 0.0, 0.0)
			_tgt_th_r = Vector3(0.18, -0.26, -0.12)
			_tgt_sn_r = Vector3(0.30, 0.0, 0.0)
			_tgt_ft_r = Vector3(-0.14, 0.0, 0.0)
			_tw_hips = 0.88
			_tw_spine = 0.92
			_tw_head = 0.92
			_tw_arm_l = 0.95
			_tw_arm_r = 0.96
			_tw_leg_l = 0.90
			_tw_leg_r = 0.90

		"op_kaido":
			# Yonko Emperor Heavy Kanabo Shoulder-Rest Stance: broad intimidating chest + Hassaikai swung over right shoulder
			out_body_pos = Vector3(0.0, -0.014 + br * 0.008, 0.0)
			_tgt_hips = Vector3(0.04, 0.22, 0.0)
			_tgt_spine = Vector3(0.10 + br * 0.025, 0.28, 0.0)
			_tgt_head = Vector3(-0.08, -0.44, 0.0)
			_tgt_sh_r = Vector3(0.0, -0.10, -0.05)
			_tgt_ua_r = Vector3(0.16, 0.28, 1.08 + br_sub * 0.02)
			_tgt_fa_r = Vector3(0.0, 1.92, 0.0)
			_tgt_hand_r = Vector3(0.18, -0.22, 0.08)
			_tgt_sh_l = Vector3(0.0, -0.06, 0.04)
			_tgt_ua_l = Vector3(0.0, -0.78, -0.82 - br_sub * 0.02)
			_tgt_fa_l = Vector3(0.0, -1.12, 0.0)
			_tgt_th_l = Vector3(-0.30, 0.14, 0.14)
			_tgt_sn_l = Vector3(0.48, 0.0, 0.0)
			_tgt_ft_l = Vector3(-0.16, 0.0, 0.0)
			_tgt_th_r = Vector3(0.20, -0.26, -0.16)
			_tgt_sn_r = Vector3(0.32, 0.0, 0.0)
			_tgt_ft_r = Vector3(-0.14, 0.0, 0.0)
			_tw_hips = 0.88
			_tw_spine = 0.90
			_tw_head = 0.90
			_tw_arm_l = 0.92
			_tw_arm_r = 0.95
			_tw_leg_l = 0.90
			_tw_leg_r = 0.90

		"op_law":
			# Surgeon of Death Kikoku Shoulder-Rest Stance: calm oblique torso, Kikoku nodachi balanced over right shoulder
			out_body_pos = Vector3(0.0, -0.004 + br * 0.005, 0.0)
			_tgt_hips = Vector3(0.02, 0.22, 0.0)
			_tgt_spine = Vector3(0.04 + br * 0.015, 0.28, 0.0)
			_tgt_head = Vector3(-0.04, -0.46, 0.0)
			_tgt_sh_r = Vector3(0.0, -0.08, -0.04)
			_tgt_ua_r = Vector3(0.10, 0.34, 1.02 + br_sub * 0.02)
			_tgt_fa_r = Vector3(0.0, 1.88, 0.0)
			_tgt_hand_r = Vector3(-0.12, -0.18, 0.08)
			_tgt_sh_l = Vector3(0.0, -0.06, 0.04)
			_tgt_ua_l = Vector3(0.0, -0.52, -1.04 - br_sub * 0.02)
			_tgt_fa_l = Vector3(0.0, -0.82, 0.0)
			_tgt_th_l = Vector3(-0.22, 0.12, 0.09)
			_tgt_sn_l = Vector3(0.36, 0.0, 0.0)
			_tgt_ft_l = Vector3(-0.12, 0.0, 0.0)
			_tgt_th_r = Vector3(0.14, -0.22, -0.10)
			_tgt_sn_r = Vector3(0.24, 0.0, 0.0)
			_tgt_ft_r = Vector3(-0.12, 0.0, 0.0)
			_tw_hips = 0.86
			_tw_spine = 0.88
			_tw_head = 0.90
			_tw_arm_l = 0.92
			_tw_arm_r = 0.95
			_tw_leg_l = 0.88
			_tw_leg_r = 0.88

		"op_shanks":
			# Red-Haired Emperor One-Arm Iaido Draw Stance: calm upright poise, left arm tucked, right hand ready on Gryphon hilt
			out_body_pos = Vector3(0.0, 0.0 + br * 0.005, 0.0)
			_tgt_hips = Vector3(0.02, 0.24, 0.0)
			_tgt_spine = Vector3(0.04 + br * 0.015, 0.32, 0.0)
			_tgt_head = Vector3(-0.04, -0.50, 0.0)
			_tgt_sh_r = Vector3(0.0, -0.12, -0.05)
			_tgt_ua_r = Vector3(0.22, -0.46, 0.94 + br_sub * 0.02)
			_tgt_fa_r = Vector3(0.0, 0.88, 0.0)
			_tgt_hand_r = Vector3(0.26, -0.18, 0.10)
			_tgt_sh_l = Vector3(0.0, 0.02, 0.04)
			_tgt_ua_l = Vector3(0.0, -0.32, -1.16)
			_tgt_fa_l = Vector3(0.0, -1.72, 0.0)
			_tgt_th_l = Vector3(-0.20, 0.12, 0.09)
			_tgt_sn_l = Vector3(0.32, 0.0, 0.0)
			_tgt_ft_l = Vector3(-0.11, 0.0, 0.0)
			_tgt_th_r = Vector3(0.14, -0.22, -0.10)
			_tgt_sn_r = Vector3(0.22, 0.0, 0.0)
			_tgt_ft_r = Vector3(-0.11, 0.0, 0.0)
			_tw_hips = 0.86
			_tw_spine = 0.90
			_tw_head = 0.92
			_tw_arm_l = 0.94
			_tw_arm_r = 0.96
			_tw_leg_l = 0.88
			_tw_leg_r = 0.88

		_:
			# Upgraded Naruto/One Piece base combat stances for all other archetypes
			out_body_pos = Vector3(0.0, -0.012 + br * 0.006, 0.0)
			_tgt_hips = Vector3(0.02, 0.16, 0.0)
			_tgt_spine = Vector3(0.07 + br * 0.02, 0.22, 0.0)
			_tgt_head = Vector3(-0.06, -0.34, 0.0)
			_tgt_th_l = Vector3(-0.24, 0.12, 0.09)
			_tgt_sn_l = Vector3(0.40, 0.0, 0.0)
			_tgt_ft_l = Vector3(-0.14, 0.0, 0.0)
			_tgt_th_r = Vector3(0.16, -0.22, -0.10)
			_tgt_sn_r = Vector3(0.28, 0.0, 0.0)
			_tgt_ft_r = Vector3(-0.14, 0.0, 0.0)
			if weapon_archetype == "dual_sword":
				_tgt_ua_l = Vector3(0.0, -0.82, -0.86 + br_sub * 0.025)
				_tgt_fa_l = Vector3(0.0, -1.35, 0.0)
				_tgt_ua_r = Vector3(0.18, -0.25, 0.96 - br_sub * 0.025)
				_tgt_fa_r = Vector3(0.0, 0.95, 0.0)
			elif weapon_archetype == "sword":
				_tgt_ua_r = Vector3(0.18, 0.28, 1.02 + br_sub * 0.025)
				_tgt_fa_r = Vector3(0.0, 0.85, 0.0)
				_tgt_hand_r = Vector3(-0.15, -0.22, 0.10)
				_tgt_ua_l = Vector3(0.0, -0.78, -0.88 - br_sub * 0.025)
				_tgt_fa_l = Vector3(0.0, -1.42, 0.0)
			elif weapon_archetype == "heavy":
				_tgt_ua_r = Vector3(-0.18, 0.65, 0.78 + br_sub * 0.02)
				_tgt_fa_r = Vector3(0.0, 1.38, 0.0)
				_tgt_hand_r = Vector3(-0.65, 0.10, -0.10)
				_tgt_ua_l = Vector3(0.0, -0.68, -0.92 - br_sub * 0.02)
				_tgt_fa_l = Vector3(0.0, -1.38, 0.0)
			else:
				_tgt_ua_l = Vector3(0.0, -0.96, -0.66 + br_sub * 0.025)
				_tgt_fa_l = Vector3(0.0, -1.12, 0.0)
				_tgt_ua_r = Vector3(0.0, 0.42, 0.92 - br_sub * 0.025)
				_tgt_fa_r = Vector3(0.0, 1.78, 0.0)
			_tw_hips = 0.80
			_tw_spine = 0.84
			_tw_head = 0.86
			_tw_arm_l = 0.88
			_tw_arm_r = 0.88
			_tw_leg_l = 0.82
			_tw_leg_r = 0.82

func _eval_hit_reaction(
	kind: String,
	progress: float,
	dir: Vector3,
	intensity: float,
	t: float
) -> void:
	var amp: float = clampf(intensity, 0.4, 2.0)
	var d: Vector3 = dir.normalized() if dir.length_squared() > 0.001 else Vector3(0.0, 0.0, -1.0)
	if _hit_snap_pending:
		out_instant_snap = true
		_hit_snap_pending = false
	out_blend_speed = 36.0

	var impulse: float = sin(clampf(progress, 0.0, 1.0) * PI)
	var shake_x: float = sin(t * 72.0) * 0.022 * clampf(1.0 - progress * 2.4, 0.0, 1.0)
	var hit_side: float = (-1.0 if d.x > 0.18 else (1.0 if d.x < -0.18 else _hit_alt_sign))

	match kind:
		"light":
			# Contract HIT-02: Authentic in-place jab/head flinch!
			# Feet planted, crisp head & upper-shoulder snap back, compact bent defensive boxing arms (NO cheering overhead arm, NO full-body backbend!)
			var whiplash: float = clampf((1.0 if progress < 0.36 else lerpf(1.0, 0.25, (progress - 0.36) / 0.64)) * minf(amp, 1.15), 0.0, 1.15)
			out_body_pos = Vector3(d.x * 0.05 * whiplash + shake_x * 0.7, 0.0, -0.08 * whiplash)
			out_body_rot = Vector3(-0.08 * whiplash, -0.14 * hit_side * whiplash, -0.04 * hit_side * whiplash)
			out_body_scale = Vector3(1.0 + 0.04 * whiplash, 1.0 - 0.04 * whiplash, 1.0 + 0.04 * whiplash)
			_tgt_hips_y_offset = -0.025 * whiplash
			_tgt_hips = Vector3(-0.03 * whiplash, -0.08 * hit_side * whiplash, 0.03 * hit_side * whiplash)
			_tgt_spine = Vector3(-0.18 * whiplash, 0.26 * hit_side * whiplash, -0.08 * hit_side * whiplash)
			_tgt_head = Vector3(-0.34 * whiplash, 0.34 * hit_side * whiplash, 0.14 * hit_side * whiplash)
			# Compact bent boxing-guard recoil arms near chest/jaw (NEVER flung straight up overhead!)
			_tgt_sh_r = Vector3(0.0, -0.08, 0.06)
			_tgt_ua_r = Vector3(0.16, 0.42, 0.62)
			_tgt_fa_r = Vector3(0.0, 1.62, 0.0)
			_tgt_sh_l = Vector3(0.0, 0.08, -0.06)
			_tgt_ua_l = Vector3(0.16, -0.46, -0.62)
			_tgt_fa_l = Vector3(0.0, -1.62, 0.0)
			# Grounded planted feet with subtle knee absorption
			_tgt_th_l = Vector3(-0.18 * whiplash, 0.0, 0.10)
			_tgt_sn_l = Vector3(0.34 * whiplash, 0.0, 0.0)
			_tgt_ft_l = Vector3(-0.16 * whiplash, 0.0, 0.0)
			_tgt_th_r = Vector3(-0.14 * whiplash, 0.0, -0.10)
			_tgt_sn_r = Vector3(0.28 * whiplash, 0.0, 0.0)
			_tgt_ft_r = Vector3(-0.14 * whiplash, 0.0, 0.0)
			out_leg_ik_l = LEG_PLANT
			out_leg_ik_r = LEG_PLANT
			out_leg_ik_w = 0.90
			_tw_hips = 0.84
			_tw_spine = 0.94
			_tw_head = 0.98
			_tw_arm_r = 0.90
			_tw_arm_l = 0.90
			_tw_leg_l = 0.76
			_tw_leg_r = 0.76

		"body_crumple":
			# Contract HIT-02/03: Standing Abdominal Gut-Fold + Visible Knee Buckle (복부 접힘·배 감싸기·무릎 힘 풀림)!
			# Both feet stay planted; knees buckle forward while upper torso folds deeply around midsection!
			var b_rise: float = clampf(0.88 + progress * 1.8, 0.0, 1.0)
			var b_tail: float = clampf(1.0 - maxf(0.0, progress - 0.50) / 0.50, 0.42, 1.0)
			var fold_b: float = b_rise * b_tail * clampf(amp, 0.92, 1.20)
			out_body_pos = Vector3(d.x * 0.05 * fold_b + shake_x * 0.7, -0.07 * fold_b, -0.10 * fold_b)
			out_body_rot = Vector3(0.06 * fold_b, -0.10 * fold_b, -0.04 * fold_b)
			out_body_scale = Vector3(1.0 + 0.07 * fold_b, 1.0 - 0.08 * fold_b, 1.0 + 0.07 * fold_b)
			_tgt_hips_y_offset = -0.16 * fold_b
			_tgt_hips = Vector3(0.08 * fold_b, -0.08 * fold_b, 0.0)
			_tgt_spine = Vector3(0.68 * fold_b, -0.16 * fold_b, -0.06 * fold_b)
			_tgt_head = Vector3(0.24 * fold_b, 0.10 * fold_b, -0.06 * fold_b)
			# Both arms fold inward clutching ribs/stomach (unmistakable gut-hit read!)
			_tgt_sh_r = Vector3(0.0, 0.24, 0.14)
			_tgt_ua_r = Vector3(0.32, 1.14, 0.78)
			_tgt_fa_r = Vector3(0.0, 1.88, 0.0)
			_tgt_sh_l = Vector3(0.0, -0.24, -0.14)
			_tgt_ua_l = Vector3(0.32, -1.14, -0.78)
			_tgt_fa_l = Vector3(0.0, -1.88, 0.0)
			# Visibly buckled knees ("무릎 힘 풀림") locked onto the floor via LEG_PLANT!
			_tgt_th_l = Vector3(-0.76 * fold_b, 0.0, 0.12)
			_tgt_sn_l = Vector3(1.26 * fold_b, 0.0, 0.0)
			_tgt_ft_l = Vector3(-0.46 * fold_b, 0.0, 0.0)
			_tgt_th_r = Vector3(-0.68 * fold_b, 0.0, -0.12)
			_tgt_sn_r = Vector3(1.16 * fold_b, 0.0, 0.0)
			_tgt_ft_r = Vector3(-0.42 * fold_b, 0.0, 0.0)
			out_leg_ik_l = LEG_PLANT
			out_leg_ik_r = LEG_PLANT
			out_leg_ik_w = clampf(fold_b, 0.0, 1.0)
			_tw_hips = 0.96
			_tw_spine = 0.98
			_tw_head = 0.95
			_tw_arm_r = 0.96
			_tw_arm_l = 0.96
			_tw_leg_l = 0.96
			_tw_leg_r = 0.96

		"low_stagger":
			# Contract MOT-02: Low-kick / shin-sweep buckle! Lead knee buckles sharply, hips drop & pitch forward catching balance.
			var lw: float = clampf((1.0 if progress < 0.44 else lerpf(1.0, 0.35, (progress - 0.44) / 0.56)) * clampf(amp, 0.75, 1.15), 0.0, 1.15)
			out_body_pos = Vector3(0.05 * hit_side * lw + shake_x * 0.6, -0.05 * lw, -0.09 * lw)
			out_body_rot = Vector3(0.10 * lw, 0.18 * hit_side * lw, 0.14 * hit_side * lw)
			out_body_scale = Vector3(1.05, 0.94, 1.05)
			_tgt_hips_y_offset = -0.14 * lw
			_tgt_hips = Vector3(0.10 * lw, 0.16 * hit_side * lw, 0.12 * hit_side * lw)
			_tgt_spine = Vector3(0.32 * lw, -0.18 * hit_side * lw, -0.10 * hit_side * lw)
			_tgt_head = Vector3(-0.14 * lw, 0.16 * hit_side * lw, 0.0)
			_tgt_ua_r = Vector3(0.12, 0.34, 0.84)
			_tgt_fa_r = Vector3(0.0, 0.95, 0.0)
			_tgt_ua_l = Vector3(0.12, -0.34, -0.84)
			_tgt_fa_l = Vector3(0.0, -0.95, 0.0)
			# Asymmetric knee buckle (front shin swept out from under stance!)
			_tgt_th_l = Vector3(-0.68 * lw, 0.0, 0.18)
			_tgt_sn_l = Vector3(1.18 * lw, 0.0, 0.0)
			_tgt_ft_l = Vector3(-0.46 * lw, 0.0, 0.0)
			_tgt_th_r = Vector3(-0.22 * lw, 0.0, -0.16)
			_tgt_sn_r = Vector3(0.68 * lw, 0.0, 0.0)
			_tgt_ft_r = Vector3(-0.34 * lw, 0.0, 0.0)
			out_leg_ik_l = LEG_PLANT
			out_leg_ik_r = LEG_PLANT
			out_leg_ik_w = clampf(lw, 0.0, 1.0)
			_tw_hips = 0.92
			_tw_spine = 0.92
			_tw_head = 0.90
			_tw_arm_r = 0.86
			_tw_arm_l = 0.86
			_tw_leg_l = 0.96
			_tw_leg_r = 0.94

		"air_hit":
			# Contract HIT-01: Clean Airborne Hit Recoil (NEVER grounded kneel, NO forced 388-deg spin!)
			var ah: float = clampf(1.0 - progress * 0.35, 0.55, 1.0) * clampf(amp, 0.75, 1.2)
			out_body_pos = Vector3(d.x * 0.06 * ah, 0.06 * impulse, -0.10 * ah)
			out_body_rot = Vector3(-0.34 * ah, 0.22 * hit_side * ah, -0.16 * hit_side * ah)
			out_body_scale = Vector3(0.96, 1.05, 0.96)
			_tgt_hips = Vector3(-0.18 * ah, 0.0, 0.0)
			_tgt_spine = Vector3(-0.28 * ah, 0.20 * hit_side * ah, -0.10 * hit_side * ah)
			_tgt_head = Vector3(-0.30 * ah, 0.18 * hit_side * ah, 0.0)
			_tgt_ua_r = Vector3(0.10, 0.28, 0.42)
			_tgt_fa_r = Vector3(0.0, 1.15, 0.0)
			_tgt_ua_l = Vector3(0.10, -0.28, -0.42)
			_tgt_fa_l = Vector3(0.0, -1.15, 0.0)
			_tgt_th_l = Vector3(-0.48, 0.0, 0.16)
			_tgt_sn_l = Vector3(0.92, 0.0, 0.0)
			_tgt_th_r = Vector3(-0.22, 0.0, -0.16)
			_tgt_sn_r = Vector3(0.68, 0.0, 0.0)
			_tw_hips = 0.90
			_tw_spine = 0.94
			_tw_head = 0.92
			_tw_arm_r = 0.88
			_tw_arm_l = 0.88
			_tw_leg_l = 0.88
			_tw_leg_r = 0.88

		"kneel":
			# Contract HIT-01/03: Explicit Grounded Long Groggy 1-Knee-Down Kneel (한쪽 무릎 꿇기)!
			# Front left foot planted in 90-deg bend; back right knee rests DIRECTLY ON FLOOR with shin horizontal along ground (ZERO running stride / floating back foot!)
			var k_drop: float = clampf(0.84 + progress * 2.4, 0.0, 1.0)
			var k_hold: float = k_drop * (1.0 if progress < 0.84 else clampf(1.0 - (progress - 0.84) / 0.16, 0.68, 1.0))
			var dizzy_w: float = sin(t * 7.4) * 0.08 * k_hold
			var dizzy_c: float = cos(t * 7.4) * 0.06 * k_hold
			out_body_pos = Vector3(dizzy_w * 0.12 + shake_x * 0.35, -0.08 * k_hold, -0.06 * k_hold)
			out_body_rot = Vector3(0.08 * k_hold, dizzy_c * 0.25, dizzy_w * 0.30)
			out_body_scale = Vector3(1.04, 0.95, 1.04)
			_tgt_hips_y_offset = -0.34 * k_hold
			_tgt_hips = Vector3(0.10 * k_hold, dizzy_c * 0.24, dizzy_w * 0.24)
			_tgt_spine = Vector3(0.48 * k_hold, dizzy_w * 0.55, dizzy_w * 0.35)
			_tgt_head = Vector3(-0.16 * k_hold, sin(t * 6.2) * 0.18 * k_hold, 0.12 * k_hold + dizzy_w * 0.5)
			# Right arm clutches gut; left arm braces right above the planted front left knee!
			_tgt_sh_r = Vector3(0.0, 0.22, 0.16)
			_tgt_ua_r = Vector3(0.30, 1.12, 0.82)
			_tgt_fa_r = Vector3(0.0, 1.84, 0.0)
			_tgt_sh_l = Vector3(0.0, -0.14, -0.18)
			_tgt_ua_l = Vector3(0.24, -0.76, -0.78)
			_tgt_fa_l = Vector3(0.0, -0.96, 0.0)
			# Front left thigh horizontal + shin vertical; back right thigh vertical down to floor + shin folded horizontal back!
			_tgt_th_l = Vector3(-1.24 * k_hold, 0.0, 0.14)
			_tgt_sn_l = Vector3(1.38 * k_hold, 0.0, 0.0)
			_tgt_ft_l = Vector3(-0.18 * k_hold, 0.0, 0.0)
			_tgt_th_r = Vector3(0.14 * k_hold, 0.0, -0.12)
			_tgt_sn_r = Vector3(1.58 * k_hold, 0.0, 0.0)
			_tgt_ft_r = Vector3(0.46 * k_hold, 0.0, 0.0)
			out_leg_ik_l = LEG_PLANT
			out_leg_ik_r = LEG_KNEEL
			out_leg_ik_h_r = 0.088
			out_leg_ik_w = k_hold
			_tw_hips = 0.98
			_tw_spine = 0.98
			_tw_head = 0.96
			_tw_arm_r = 0.96
			_tw_arm_l = 0.96
			_tw_leg_l = 0.98
			_tw_leg_r = 0.98

		"downed":
			# GetAmped Flat Ground KO Sprawl with X X face angled cleanly toward quarter-view camera!
			var down_f: float = 1.0 if progress < 0.82 else clampf(1.0 - (progress - 0.82) / 0.18, 0.0, 1.0)
			out_body_pos = Vector3(0.0, 0.14 * down_f, 0.0)
			out_body_rot = Vector3(-1.42 * down_f, 0.0, 0.10 * down_f)
			out_body_scale = Vector3(1.02, 0.97, 1.02)
			_tgt_hips = Vector3(-0.06 * down_f, 0.0, 0.0)
			_tgt_spine = Vector3(0.06 * down_f, 0.0, 0.0)
			_tgt_head = Vector3(0.14 * down_f, 0.08 * down_f, 0.14 * down_f)
			_tgt_ua_r = Vector3(0.0, 0.18, -0.52 * down_f)
			_tgt_fa_r = Vector3(0.0, 0.30, 0.0)
			_tgt_ua_l = Vector3(0.0, -0.18, 0.52 * down_f)
			_tgt_fa_l = Vector3(0.0, -0.30, 0.0)
			_tgt_th_l = Vector3(-0.10 * down_f, 0.0, 0.18 * down_f)
			_tgt_sn_l = Vector3(0.16 * down_f, 0.0, 0.0)
			_tgt_th_r = Vector3(-0.08 * down_f, 0.0, -0.18 * down_f)
			_tgt_sn_r = Vector3(0.14 * down_f, 0.0, 0.0)
			_tw_hips = 0.92
			_tw_spine = 0.90
			_tw_head = 0.90
			_tw_arm_r = 0.92
			_tw_arm_l = 0.92
			_tw_leg_l = 0.90
			_tw_leg_r = 0.90

		"heavy":
			# Dramatic Tekken / Guilty Gear C-Shape Gut-Fold Stagger: 44-deg doubled-over crunch, deep knee buckle, arm clutching gut!
			var rise: float = clampf(0.84 + progress * 1.8, 0.0, 1.0)
			var tail: float = clampf(1.0 - maxf(0.0, progress - 0.50) / 0.50, 0.52, 1.0)
			var fold: float = rise * tail * minf(amp, 1.25)
			out_body_pos = Vector3(d.x * 0.14 * fold + shake_x * 1.3, 0.0, -0.28 * fold)
			out_body_rot = Vector3(0.28 * fold, -0.28 * fold, -0.12 * fold)
			out_body_scale = Vector3(1.0 + 0.13 * fold, 1.0 - 0.14 * fold, 1.0 + 0.13 * fold)
			_tgt_hips_y_offset = -0.18 * fold
			_tgt_hips = Vector3(0.24 * fold, -0.22 * fold, -0.10 * fold)
			_tgt_spine = Vector3(0.76 * fold, -0.44 * fold, -0.20 * fold)
			_tgt_head = Vector3(-0.34 * fold, 0.28 * fold, -0.18 * fold)
			# Right arm clutches gut deeply; left arm whips outward-high for unmistakable impact force!
			_tgt_sh_r = Vector3(0.0, 0.22, 0.16)
			_tgt_ua_r = Vector3(0.32, 1.12, 0.84)
			_tgt_fa_r = Vector3(0.0, 1.86, 0.0)
			_tgt_sh_l = Vector3(0.0, -0.24, -0.22)
			_tgt_ua_l = Vector3(-0.32, -0.58, -0.96)
			_tgt_fa_l = Vector3(0.0, -0.45, 0.0)
			# Deep buckled athletic knees
			_tgt_th_l = Vector3(-0.56 * fold, 0.0, 0.16)
			_tgt_sn_l = Vector3(1.06 * fold, 0.0, 0.0)
			_tgt_ft_l = Vector3(-0.46 * fold, 0.0, 0.0)
			_tgt_th_r = Vector3(-0.48 * fold, 0.0, -0.16)
			_tgt_sn_r = Vector3(0.94 * fold, 0.0, 0.0)
			_tgt_ft_r = Vector3(-0.42 * fold, 0.0, 0.0)
			_tw_hips = 0.96
			_tw_spine = 1.0
			_tw_head = 0.98
			_tw_arm_r = 0.96
			_tw_arm_l = 0.96
			_tw_leg_l = 0.94
			_tw_leg_r = 0.94

		"launch":
			# Contract HIT-03: Clean upward skyward pop along launch vector (chin & chest lifted up, NO arbitrary 388.8-deg helicopter spin!)
			var l_arc: float = clampf(1.0 - progress * 0.28, 0.62, 1.0)
			out_body_pos = Vector3(d.x * 0.06, 0.14 * impulse, d.z * 0.06)
			out_body_rot = Vector3(-0.56 * l_arc * minf(amp, 1.15), 0.16 * sin(progress * PI), -d.x * 0.18)
			out_body_scale = Vector3(0.95, 1.08, 0.95)
			_tgt_hips = Vector3(-0.24 * l_arc, 0.0, 0.0)
			_tgt_spine = Vector3(-0.46 * l_arc, 0.0, 0.0)
			_tgt_head = Vector3(-0.36 * l_arc, 0.0, 0.0)
			# Arms trailing slightly downward-outward from rising momentum (natural skyward lift!)
			_tgt_ua_r = Vector3(0.14, 0.28, 0.56)
			_tgt_fa_r = Vector3(0.0, 0.72, 0.0)
			_tgt_ua_l = Vector3(0.14, -0.28, -0.56)
			_tgt_fa_l = Vector3(0.0, -0.72, 0.0)
			_tgt_th_l = Vector3(-0.46, 0.0, 0.18)
			_tgt_sn_l = Vector3(1.02, 0.0, 0.0)
			_tgt_th_r = Vector3(0.22, 0.0, -0.18)
			_tgt_sn_r = Vector3(0.58, 0.0, 0.0)
			_tw_hips = 0.90
			_tw_spine = 0.94
			_tw_head = 0.92
			_tw_arm_r = 0.90
			_tw_arm_l = 0.90
			_tw_leg_l = 0.90
			_tw_leg_r = 0.90

		"knockback":
			# Clearly blown backward horizontally through the air (55 deg supine blowback, limbs thrown forward, unmistakably distinct from standing light/heavy stagger!)
			var k_env: float = clampf(1.0 - progress * 0.25, 0.55, 1.0)
			out_body_pos = Vector3(d.x * 0.16 * k_env, 0.22 * k_env, d.z * 0.18 * k_env)
			out_body_rot = Vector3(-0.96 * k_env, 0.0, -d.x * 0.42 * k_env)
			out_body_scale = Vector3(0.94, 0.96, 1.14)
			_tgt_hips = Vector3(-0.24 * k_env, 0.0, -d.x * 0.18)
			_tgt_spine = Vector3(-0.34 * k_env, 0.0, -d.x * 0.22)
			# Head lifted slightly toward camera so > < wince stays readable while flying back!
			_tgt_head = Vector3(0.28 * k_env, 0.0, 0.12)
			_tgt_ua_r = Vector3(0.0, 1.18, -0.45)
			_tgt_fa_r = Vector3(0.0, 0.35, 0.0)
			_tgt_ua_l = Vector3(0.0, -1.18, 0.45)
			_tgt_fa_l = Vector3(0.0, -0.35, 0.0)
			_tgt_th_l = Vector3(-0.32, 0.0, 0.16)
			_tgt_sn_l = Vector3(0.55, 0.0, 0.0)
			_tgt_th_r = Vector3(-0.22, 0.0, -0.16)
			_tgt_sn_r = Vector3(0.42, 0.0, 0.0)
			_tw_hips = 0.90
			_tw_spine = 0.94
			_tw_head = 0.88
			_tw_arm_r = 0.92
			_tw_arm_l = 0.92
			_tw_leg_l = 0.86
			_tw_leg_r = 0.86

		"wall_splat":
			# Flattened pancake against wall (0..0.42), then peels off elastically (0.42..1.0)
			var crush: float = 1.0 if progress < 0.42 else clampf(1.0 - (progress - 0.42) / 0.58, 0.0, 1.0)
			var peel: float = clampf((progress - 0.42) / 0.58, 0.0, 1.0)
			out_body_pos = d * (0.26 * crush) + Vector3(0.0, -0.04 * peel, 0.0)
			out_body_rot = Vector3(d.z * 0.22 * crush + 0.32 * peel, 0.0, -d.x * 0.25 * crush)
			out_body_scale = Vector3(
				lerpf(1.0, 1.32, crush),
				lerpf(1.0, 1.08, crush),
				lerpf(1.0, 0.56, crush)
			)
			_tgt_spine = Vector3(0.28 * peel, 0.0, 0.0)
			_tgt_head = Vector3(0.45 * peel - 0.20 * crush, 0.0, 0.18)
			# Starfish splat limbs
			_tgt_ua_r = Vector3(0.0, 0.15 * peel, -0.75 * crush + 0.65 * peel)
			_tgt_fa_r = Vector3(0.0, 0.25, 0.0)
			_tgt_ua_l = Vector3(0.0, -0.15 * peel, 0.75 * crush - 0.65 * peel)
			_tgt_fa_l = Vector3(0.0, -0.25, 0.0)
			_tgt_th_r = Vector3(-0.18 * peel, 0.0, -0.45 * crush)
			_tgt_sn_r = Vector3(0.35 * peel, 0.0, 0.0)
			_tgt_th_l = Vector3(-0.18 * peel, 0.0, 0.45 * crush)
			_tgt_sn_l = Vector3(0.35 * peel, 0.0, 0.0)
			_tw_spine = 0.90
			_tw_head = 0.90
			_tw_arm_r = 0.95
			_tw_arm_l = 0.95
			_tw_leg_r = 0.92
			_tw_leg_l = 0.92

		"ground_bounce":
			# Slammed supine ONTO the arena floor (0..0.30) then elastic upward rebound (0.30..1.0)
			var impact_flat: float = 1.0 - clampf(progress / 0.34, 0.0, 1.0)
			var rebound: float = sin(clampf((progress - 0.20) / 0.80, 0.0, 1.0) * PI)
			out_body_pos = Vector3(0.0, 0.16 * impact_flat + 0.50 * rebound + 0.14 * (1.0 - impact_flat), 0.0)
			out_body_rot = Vector3(lerpf(-1.26, -0.42, clampf(progress * 1.05, 0.0, 1.0)), 0.0, -d.x * 0.22)
			out_body_scale = Vector3(
				lerpf(0.95, 1.24, impact_flat),
				lerpf(1.12, 0.82, impact_flat),
				lerpf(0.95, 1.20, impact_flat)
			)
			_tgt_hips = Vector3(-0.18 * impact_flat + 0.12 * rebound, 0.0, 0.0)
			_tgt_spine = Vector3(-0.22 * impact_flat + 0.28 * rebound, 0.0, 0.0)
			_tgt_head = Vector3(-0.28 * impact_flat + 0.20 * rebound, 0.0, 0.0)
			_tgt_ua_r = Vector3(0.0, 0.35, -0.55 * impact_flat + 0.45 * rebound)
			_tgt_fa_r = Vector3(0.0, 0.35, 0.0)
			_tgt_ua_l = Vector3(0.0, -0.35, 0.55 * impact_flat - 0.45 * rebound)
			_tgt_fa_l = Vector3(0.0, -0.35, 0.0)
			_tgt_th_r = Vector3(-0.22 * impact_flat - 0.38 * rebound, 0.0, -0.24 * impact_flat)
			_tgt_sn_r = Vector3(0.32 * impact_flat + 0.72 * rebound, 0.0, 0.0)
			_tgt_th_l = Vector3(-0.22 * impact_flat - 0.38 * rebound, 0.0, 0.24 * impact_flat)
			_tgt_sn_l = Vector3(0.32 * impact_flat + 0.72 * rebound, 0.0, 0.0)
			out_leg_ik_l = LEG_NONE
			out_leg_ik_r = LEG_NONE
			out_leg_ik_w = 0.0
			_tw_hips = 0.85
			_tw_spine = 0.90
			_tw_head = 0.88
			_tw_arm_r = 0.92
			_tw_arm_l = 0.92
			_tw_leg_r = 0.88
			_tw_leg_l = 0.88

		"screw_spin":
			# Tekken 7 Horizontal Corkscrew Spin (360+ deg roll along Z while airborne toward floor!)
			out_instant_snap = true
			var spin_roll: float = progress * TAU * 1.15
			out_body_pos = Vector3(d.x * 0.12, 0.24, d.z * 0.12)
			out_body_rot = Vector3(-0.84, 0.0, spin_roll)
			out_body_scale = Vector3(0.95, 1.06, 0.95)
			_tgt_hips = Vector3(-0.18, 0.0, 0.0)
			_tgt_spine = Vector3(-0.26, 0.0, 0.0)
			_tgt_head = Vector3(0.20, 0.0, 0.0)
			_tgt_ua_r = Vector3(0.10, 0.42, 0.52)
			_tgt_fa_r = Vector3(0.0, 0.85, 0.0)
			_tgt_ua_l = Vector3(0.10, -0.42, -0.52)
			_tgt_fa_l = Vector3(0.0, -0.85, 0.0)
			_tgt_th_l = Vector3(-0.42, 0.0, 0.16)
			_tgt_sn_l = Vector3(0.58, 0.0, 0.0)
			_tgt_th_r = Vector3(-0.28, 0.0, -0.16)
			_tgt_sn_r = Vector3(0.46, 0.0, 0.0)
			out_leg_ik_l = LEG_NONE
			out_leg_ik_r = LEG_NONE
			out_leg_ik_w = 0.0
			_tw_hips = 0.94
			_tw_spine = 0.96
			_tw_head = 0.92
			_tw_arm_r = 0.92
			_tw_arm_l = 0.92
			_tw_leg_l = 0.92
			_tw_leg_r = 0.92

		"screw_slide":
			# Tekken 7 Supine Tailspin Slide: back/shoulders low on floor while BOTH legs hoist straight up to the sky!
			out_instant_snap = true
			var settle_s: float = clampf(1.0 - maxf(0.0, progress - 0.82) / 0.18 * 0.15, 0.85, 1.0)
			out_body_pos = Vector3(0.0, 0.18, 0.0)
			out_body_rot = Vector3(-1.46, 0.0, 0.0)
			out_body_scale = Vector3(1.02, 0.98, 1.02)
			_tgt_hips = Vector3(0.0, 0.0, 0.0)
			_tgt_spine = Vector3(0.12, 0.0, 0.0)
			_tgt_head = Vector3(0.22, 0.0, 0.08)
			_tgt_ua_r = Vector3(0.0, 0.24, -0.56)
			_tgt_fa_r = Vector3(0.0, 0.34, 0.0)
			_tgt_ua_l = Vector3(0.0, -0.24, 0.56)
			_tgt_fa_l = Vector3(0.0, -0.34, 0.0)
			# Both thighs pitched sharply toward chest (-1.52 rad) with shins straight -> both feet >= 1.05m above floor!
			_tgt_th_l = Vector3(-1.52 * settle_s, 0.0, 0.08)
			_tgt_sn_l = Vector3(0.04, 0.0, 0.0)
			_tgt_ft_l = Vector3(-0.18, 0.0, 0.0)
			_tgt_th_r = Vector3(-1.52 * settle_s, 0.0, -0.08)
			_tgt_sn_r = Vector3(0.04, 0.0, 0.0)
			_tgt_ft_r = Vector3(-0.18, 0.0, 0.0)
			out_leg_ik_l = LEG_NONE
			out_leg_ik_r = LEG_NONE
			out_leg_ik_w = 0.0
			_tw_hips = 0.98
			_tw_spine = 0.98
			_tw_head = 0.96
			_tw_arm_r = 0.94
			_tw_arm_l = 0.94
			_tw_leg_l = 1.0
			_tw_leg_r = 1.0

		"escape_backflip":
			# VV Air Combo Escape: 0.36s crisp 360-deg backward tuck somersault (inverted feet > head at midpoint!)
			out_instant_snap = true
			var tuck: float = sin(clampf(progress, 0.0, 1.0) * PI)
			out_body_pos = Vector3(0.0, 0.24 * tuck, 0.0)
			out_body_rot = Vector3(-TAU * clampf(progress, 0.0, 1.0), 0.0, 0.0)
			out_body_scale = Vector3(1.0, 1.0, 1.0)
			_tgt_hips = Vector3(0.18 * tuck, 0.0, 0.0)
			_tgt_spine = Vector3(0.42 * tuck, 0.0, 0.0)
			_tgt_head = Vector3(0.24 * tuck, 0.0, 0.0)
			_tgt_ua_r = Vector3(0.24 * tuck, 0.85 * tuck, 0.62 * tuck)
			_tgt_fa_r = Vector3(0.0, 1.45 * tuck, 0.0)
			_tgt_ua_l = Vector3(0.24 * tuck, -0.85 * tuck, -0.62 * tuck)
			_tgt_fa_l = Vector3(0.0, -1.45 * tuck, 0.0)
			_tgt_th_l = Vector3(-1.12 * tuck, 0.0, 0.12)
			_tgt_sn_l = Vector3(1.42 * tuck, 0.0, 0.0)
			_tgt_ft_l = Vector3(-0.24 * tuck, 0.0, 0.0)
			_tgt_th_r = Vector3(-1.12 * tuck, 0.0, -0.12)
			_tgt_sn_r = Vector3(1.42 * tuck, 0.0, 0.0)
			_tgt_ft_r = Vector3(-0.24 * tuck, 0.0, 0.0)
			out_leg_ik_l = LEG_NONE
			out_leg_ik_r = LEG_NONE
			out_leg_ik_w = 0.0
			_tw_hips = 0.96
			_tw_spine = 0.96
			_tw_head = 0.94
			_tw_arm_r = 0.94
			_tw_arm_l = 0.94
			_tw_leg_l = 0.96
			_tw_leg_r = 0.96

		"escape_tech_stand":
			# VV Ground-Bound Instant Tech Stand: 0.24s crisp elastic spring-up into ready combat stance!
			var kip: float = 1.0 - clampf(progress, 0.0, 1.0)
			out_body_pos = Vector3(0.0, -0.14 * kip, -0.10 * kip)
			out_body_rot = Vector3(0.26 * kip, 0.0, 0.0)
			out_body_scale = Vector3(1.0 + 0.06 * kip, 1.0 - 0.06 * kip, 1.0 + 0.06 * kip)
			_tgt_hips_y_offset = -0.12 * kip
			_tgt_hips = Vector3(0.12 * kip, 0.0, 0.0)
			_tgt_spine = Vector3(0.28 * kip, 0.0, 0.0)
			_tgt_head = Vector3(-0.14 * kip, 0.0, 0.0)
			_tgt_ua_r = Vector3(0.16, 0.48, 0.56)
			_tgt_fa_r = Vector3(0.0, 1.15, 0.0)
			_tgt_ua_l = Vector3(0.16, -0.48, -0.56)
			_tgt_fa_l = Vector3(0.0, -1.15, 0.0)
			_tgt_th_l = Vector3(-0.48 * kip, 0.0, 0.14)
			_tgt_sn_l = Vector3(0.88 * kip, 0.0, 0.0)
			_tgt_ft_l = Vector3(-0.36 * kip, 0.0, 0.0)
			_tgt_th_r = Vector3(-0.40 * kip, 0.0, -0.14)
			_tgt_sn_r = Vector3(0.76 * kip, 0.0, 0.0)
			_tgt_ft_r = Vector3(-0.32 * kip, 0.0, 0.0)
			if progress < 0.35:
				out_leg_ik_l = LEG_NONE
				out_leg_ik_r = LEG_NONE
				out_leg_ik_w = 0.0
			else:
				out_leg_ik_l = LEG_PLANT
				out_leg_ik_r = LEG_PLANT
				out_leg_ik_w = clampf((progress - 0.35) / 0.65, 0.0, 1.0)
			_tw_hips = 0.94
			_tw_spine = 0.94
			_tw_head = 0.92
			_tw_arm_r = 0.90
			_tw_arm_l = 0.90
			_tw_leg_l = 0.94
			_tw_leg_r = 0.94

func _eval_attack(
	t: float,
	attack_phase: String,
	attack_id: String,
	attack_progress: float,
	weapon_archetype: String,
	phase_progress: float,
	style: String
) -> void:
	var ph: String = attack_phase if attack_phase != "" else "active"
	var p: float = clampf(phase_progress if phase_progress > 0.0 else attack_progress, 0.0, 1.0)
	if ph == "recovery":
		p = _recovery_snap_u(p, 0.16)
	var changed_move: bool = (_last_attack_id != attack_id or _last_attack_style != style)
	var entering_active: bool = (ph == "active" and (_last_phase != "active" or p < 0.22 or changed_move))
	_last_attack_id = attack_id
	_last_attack_style = style
	_last_phase = ph

	if ph == "active":
		out_blend_speed = 36.0
		if entering_active:
			out_instant_snap = true
	elif ph == "windup":
		out_blend_speed = 28.0
		if changed_move:
			out_instant_snap = true
	else:
		out_blend_speed = 18.0

	var is_spin_active: bool = ((style == "spin_slash_360" or style == "aqua_rising_launch") and ph == "active")
	if _was_active_spin and not is_spin_active:
		out_wrap_yaw_on_entry = true
	_was_active_spin = is_spin_active

	var ease_out: float = 1.0 - pow(1.0 - p, 2.2)

	match style:
		"jab_left":
			if ph == "windup":
				# Compact upright boxing coil: BOTH boots firmly planted on floor (ZERO deep lunge / floating back leg!)
				out_body_pos = Vector3(0.0, -0.04, -0.05)
				out_body_rot = Vector3(0.05, 0.20, 0.0)
				out_body_scale = Vector3(1.04, 0.96, 1.03)
				_tgt_hips = Vector3(0.04, 0.22, 0.0)
				_tgt_spine = Vector3(0.08, 0.44, 0.0)
				_tgt_head = Vector3(-0.06, -0.48, 0.0)
				_tgt_sh_l = Vector3(0.0, 0.16, 0.04)
				_tgt_ua_l = Vector3(0.0, -0.82, -0.68)
				_tgt_fa_l = Vector3(0.0, -1.88, 0.0)
				_tgt_ua_r = Vector3(0.0, 0.98, 0.72)
				_tgt_fa_r = Vector3(0.0, 1.92, 0.0)
				_tgt_th_l = Vector3(-0.26, 0.0, 0.12)
				_tgt_sn_l = Vector3(0.48, 0.0, 0.0)
				_tgt_th_r = Vector3(0.12, 0.0, -0.12)
				_tgt_sn_r = Vector3(0.30, 0.0, 0.0)
				out_leg_ik_l = LEG_PLANT
				out_leg_ik_r = LEG_PLANT
				out_leg_ik_w = 0.95
				_tw_hips = 0.82
				_tw_spine = 0.92
				_tw_head = 0.88
				_tw_arm_l = 0.96
				_tw_arm_r = 0.90
				_tw_leg_l = 0.84
				_tw_leg_r = 0.84
			elif ph == "active":
				# Crisp upright boxing head-jab: left glove snaps straight to chin/jaw height while BOTH feet stay planted!
				out_blend_speed = 64.0
				out_body_pos = Vector3(0.0, -0.03, 0.16)
				out_body_rot = Vector3(0.06, -0.22, 0.0)
				out_body_scale = Vector3(0.97, 1.01, 1.08)
				_tgt_hips = Vector3(0.05, -0.26, 0.0)
				_tgt_spine = Vector3(0.08, -0.56, 0.0)
				_tgt_head = Vector3(-0.06, 0.58, 0.0)
				_tgt_sh_l = Vector3(0.0, -0.26, 0.10)
				_tgt_ua_l = Vector3(0.0, -0.82, 0.24)
				_tgt_fa_l = Vector3(0.0, -0.04, 0.0)
				_tgt_ua_r = Vector3(0.0, 0.96, 0.74)
				_tgt_fa_r = Vector3(0.0, 1.96, 0.0)
				_tgt_th_l = Vector3(-0.32, 0.0, 0.12)
				_tgt_sn_l = Vector3(0.54, 0.0, 0.0)
				_tgt_ft_l = Vector3(-0.22, 0.0, 0.0)
				_tgt_th_r = Vector3(0.16, 0.0, -0.12)
				_tgt_sn_r = Vector3(0.28, 0.0, 0.0)
				_tgt_ft_r = Vector3(-0.26, 0.0, 0.0)
				out_leg_ik_l = LEG_PLANT
				out_leg_ik_r = LEG_PLANT
				out_leg_ik_w = 1.0
				out_contact_fit = 0.72
				out_contact_fit_max = 0.28
				_tw_hips = 0.88
				_tw_spine = 0.96
				_tw_head = 0.92
				_tw_arm_l = 0.99
				_tw_arm_r = 0.92
				_tw_leg_l = 0.90
				_tw_leg_r = 0.90
			else:
				out_body_pos = Vector3(0.0, -0.02 * (1.0 - p), lerpf(0.14, 0.0, p))
				_tgt_spine = Vector3(0.06, lerpf(-0.40, -0.06, p), 0.0)
				_tgt_ua_l = Vector3(0.0, lerpf(-0.88, -0.85, p), lerpf(0.08, -0.75, p))
				_tgt_fa_l = Vector3(0.0, lerpf(-0.35, -1.65, p), 0.0)
				out_leg_ik_l = LEG_PLANT
				out_leg_ik_r = LEG_PLANT
				out_leg_ik_w = 1.0 - p
				_tw_spine = 0.70 * (1.0 - p * 0.6)
				_tw_arm_l = 0.78 * (1.0 - p * 0.6)

		"cross_right":
			var is_body_cross: bool = (active_hit_zone == "body")
			if ph == "windup":
				# Athletic UFC right-cross load with BOTH feet firmly planted
				out_body_pos = Vector3(0.0, -0.09 if is_body_cross else -0.05, -0.08)
				out_body_rot = Vector3(0.10 if is_body_cross else 0.06, -0.24, 0.0)
				out_body_scale = Vector3(1.06, 0.94, 1.04)
				_tgt_hips = Vector3(0.08, -0.32, 0.0)
				_tgt_spine = Vector3(0.14 if is_body_cross else 0.10, -0.54, 0.0)
				_tgt_head = Vector3(-0.10, 0.62, 0.0)
				_tgt_sh_r = Vector3(0.0, -0.22, 0.0)
				_tgt_ua_r = Vector3(0.0, 0.34, 0.88)
				_tgt_fa_r = Vector3(0.0, 1.92, 0.0)
				_tgt_ua_l = Vector3(0.0, -1.08, -0.44)
				_tgt_fa_l = Vector3(0.0, -1.42, 0.0)
				_tgt_th_l = Vector3(-0.32, 0.0, 0.12)
				_tgt_sn_l = Vector3(0.58, 0.0, 0.0)
				_tgt_th_r = Vector3(0.16, 0.0, -0.12)
				_tgt_sn_r = Vector3(0.34, 0.0, 0.0)
				out_leg_ik_l = LEG_PLANT
				out_leg_ik_r = LEG_PLANT
				out_leg_ik_w = 0.95
				_tw_hips = 0.84
				_tw_spine = 0.95
				_tw_head = 0.90
				_tw_arm_r = 0.96
				_tw_arm_l = 0.90
				_tw_leg_l = 0.86
				_tw_leg_r = 0.86
			elif ph == "active":
				# Grounded right straight (head height when head-zone, gut height when body-zone; BOTH feet planted!)
				out_blend_speed = 66.0
				out_body_pos = Vector3(0.0, -0.10 if is_body_cross else -0.04, 0.22)
				out_body_rot = Vector3(0.12 if is_body_cross else 0.07, 0.24, 0.0)
				out_body_scale = Vector3(0.95, 1.01, 1.12)
				_tgt_hips = Vector3(0.08 if is_body_cross else 0.05, 0.34, 0.0)
				_tgt_spine = Vector3(0.20 if is_body_cross else 0.10, 0.60, 0.0)
				_tgt_head = Vector3(-0.12, -0.68, 0.0)
				_tgt_sh_r = Vector3(0.0, 0.28, -0.06 if not is_body_cross else 0.06)
				_tgt_ua_r = Vector3(0.0, 0.56, 0.14 if is_body_cross else -0.20)
				_tgt_fa_r = Vector3(0.0, 0.10 if is_body_cross else 0.04, 0.0)
				_tgt_ua_l = Vector3(0.0, -0.38, -0.80)
				_tgt_fa_l = Vector3(0.0, -1.86, 0.0)
				_tgt_th_l = Vector3(-0.36, 0.0, 0.12)
				_tgt_sn_l = Vector3(0.60, 0.0, 0.0)
				_tgt_ft_l = Vector3(-0.24, 0.0, 0.0)
				_tgt_th_r = Vector3(0.20, 0.0, -0.12)
				_tgt_sn_r = Vector3(0.30, 0.0, 0.0)
				_tgt_ft_r = Vector3(-0.28, 0.0, 0.0)
				out_leg_ik_l = LEG_PLANT
				out_leg_ik_r = LEG_PLANT
				out_leg_ik_w = 1.0
				out_contact_fit = 0.76
				out_contact_fit_max = 0.32
				_tw_hips = 0.90
				_tw_spine = 0.98
				_tw_head = 0.94
				_tw_arm_r = 0.99
				_tw_arm_l = 0.92
				_tw_leg_l = 0.90
				_tw_leg_r = 0.90
			else:
				out_body_pos = Vector3(0.0, -0.02 * (1.0 - p), lerpf(0.18, 0.0, p))
				_tgt_spine = Vector3(lerpf(0.14, 0.05, p), lerpf(0.42, 0.08, p), 0.0)
				_tgt_ua_r = Vector3(0.0, lerpf(0.55, 0.50, p), lerpf(0.05, 0.85, p))
				_tgt_fa_r = Vector3(0.0, lerpf(0.35, 1.65, p), 0.0)
				out_leg_ik_l = LEG_PLANT
				out_leg_ik_r = LEG_PLANT
				out_leg_ik_w = 1.0 - p
				_tw_spine = 0.70 * (1.0 - p * 0.65)
				_tw_arm_r = 0.78 * (1.0 - p * 0.65)

		"sky_upper_launch":
			# Unmistakable Grounded Skyward Launcher (Shoryuken / Rising Uppercut / Vertical Upward Sword Slash!)
			# Keeps feet planted on the ground while rocketing fist/glove/blade straight up to the sky so player presses [V]!
			if ph == "windup":
				out_body_pos = Vector3(0.0, -0.14, -0.06)
				out_body_rot = Vector3(0.20, -0.44, 0.0)
				out_body_scale = Vector3(1.12, 0.84, 1.10)
				_tgt_hips = Vector3(0.24, -0.34, 0.0)
				_tgt_spine = Vector3(0.42, -0.52, 0.0)
				_tgt_head = Vector3(-0.34, 0.64, 0.0)
				_tgt_sh_r = Vector3(0.0, -0.14, 0.22)
				_tgt_ua_r = Vector3(0.0, 0.22, 1.24)
				_tgt_fa_r = Vector3(0.0, 1.48, 0.0)
				if weapon_archetype in SWORD_ARCHETYPES:
					_tgt_hand_r = Vector3(0.55, 0.0, 0.0)
				_tgt_ua_l = Vector3(0.0, -1.16, -0.38)
				_tgt_fa_l = Vector3(0.0, -1.48, 0.0)
				_tgt_th_l = Vector3(-0.84, 0.0, 0.14)
				_tgt_sn_l = Vector3(1.52, 0.0, 0.0)
				_tgt_ft_l = Vector3(-0.56, 0.0, 0.0)
				_tgt_th_r = Vector3(-0.68, 0.0, -0.18)
				_tgt_sn_r = Vector3(1.38, 0.0, 0.0)
				_tgt_ft_r = Vector3(-0.48, 0.0, 0.0)
				_tw_hips = 0.94
				_tw_spine = 0.98
				_tw_head = 0.94
				_tw_arm_r = 1.0
				_tw_arm_l = 0.94
				_tw_leg_l = 0.94
				_tw_leg_r = 0.94
			elif ph == "active":
				out_blend_speed = 64.0
				var rise_t: float = clampf(0.72 + p * 1.28, 0.0, 1.0)
				out_body_pos = Vector3(0.0, lerpf(0.01, 0.05, rise_t), lerpf(0.22, 0.34, rise_t))
				out_body_rot = Vector3(lerpf(0.10, -0.22, rise_t), lerpf(-0.28, 0.42, rise_t), 0.0)
				out_body_scale = Vector3(0.90, 1.18, 0.92)
				_tgt_hips = Vector3(lerpf(0.12, -0.18, rise_t), lerpf(-0.14, 0.36, rise_t), 0.0)
				_tgt_spine = Vector3(lerpf(0.18, -0.40, rise_t), lerpf(-0.20, 0.56, rise_t), 0.0)
				_tgt_head = Vector3(lerpf(-0.10, 0.24, rise_t), lerpf(0.24, -0.68, rise_t), 0.0)
				_tgt_sh_r = Vector3(0.0, 0.18, -0.40)
				_tgt_ua_r = Vector3(0.0, lerpf(1.08, 0.62, rise_t), lerpf(0.45, -1.72, rise_t))
				_tgt_fa_r = Vector3(0.0, lerpf(1.05, 0.10, rise_t), 0.0)
				if weapon_archetype in SWORD_ARCHETYPES:
					_tgt_hand_r = Vector3(lerpf(0.25, -0.35, rise_t), 0.0, 0.0)
				_tgt_ua_l = Vector3(0.0, -0.32, -0.86)
				_tgt_fa_l = Vector3(0.0, -1.35, 0.0)
				_tgt_th_l = Vector3(-0.46, 0.0, 0.14)
				_tgt_sn_l = Vector3(0.68, 0.0, 0.0)
				_tgt_th_r = Vector3(0.32, 0.0, -0.14)
				_tgt_sn_r = Vector3(0.38, 0.0, 0.0)
				_tw_hips = 0.96
				_tw_spine = 1.0
				_tw_head = 0.94
				_tw_arm_r = 1.0
				_tw_arm_l = 0.92
				_tw_leg_l = 0.88
				_tw_leg_r = 0.88
			else:
				out_body_pos = Vector3(0.0, lerpf(0.02, 0.0, p), lerpf(0.22, 0.0, p))
				out_body_rot = Vector3(lerpf(-0.18, 0.0, p), lerpf(0.30, 0.0, p), 0.0)
				_tgt_spine = Vector3(lerpf(-0.32, 0.04, p), lerpf(0.42, 0.0, p), 0.0)
				_tgt_ua_r = Vector3(0.0, lerpf(0.62, 0.45, p), lerpf(-1.62, 0.85, p))
				_tgt_fa_r = Vector3(0.0, lerpf(0.14, 1.35, p), 0.0)
				_tw_spine = 0.84 * (1.0 - p * 0.65)
				_tw_arm_r = 0.90 * (1.0 - p * 0.65)

		"sky_kick_launch":
			# Athletic Sanji / Taekwondo Forward-Rising Sky-Kick Launcher!
			# Sweeps FORWARD and UPWARD through the victim's chest/jaw (NO 1.9m vertical whiff over own head, NO -60 deg wooden plank lean!)
			var use_left_lk: bool = (active_contact_limb == "left_foot")
			var lk_sgn: float = -1.0 if use_left_lk else 1.0
			if ph == "windup":
				out_body_pos = Vector3(0.0, -0.10, 0.02)
				out_body_rot = Vector3(0.14, -0.28 * lk_sgn, 0.04 * lk_sgn)
				out_body_scale = Vector3(1.06, 0.92, 1.05)
				_tgt_hips = Vector3(0.14, -0.22 * lk_sgn, 0.04 * lk_sgn)
				_tgt_spine = Vector3(0.24, -0.32 * lk_sgn, 0.04 * lk_sgn)
				_tgt_head = Vector3(-0.20, 0.44 * lk_sgn, 0.0)
				_tgt_ua_l = Vector3(0.0, -0.62, -0.92)
				_tgt_fa_l = Vector3(0.0, -0.55, 0.0)
				_tgt_ua_r = Vector3(0.0, 0.35, 0.90)
				_tgt_fa_r = Vector3(0.0, 1.32, 0.0)
				if use_left_lk:
					_tgt_th_r = Vector3(-0.56, 0.0, -0.14)
					_tgt_sn_r = Vector3(1.06, 0.0, 0.0)
					_tgt_th_l = Vector3(-0.98, 0.0, 0.16)
					_tgt_sn_l = Vector3(1.76, 0.0, 0.0)
				else:
					_tgt_th_l = Vector3(-0.56, 0.0, 0.14)
					_tgt_sn_l = Vector3(1.06, 0.0, 0.0)
					_tgt_th_r = Vector3(-0.98, 0.0, -0.16)
					_tgt_sn_r = Vector3(1.76, 0.0, 0.0)
				out_leg_ik_l = LEG_PLANT
				out_leg_ik_r = LEG_PLANT
				out_leg_ik_w = 0.90
				_tw_hips = 0.94
				_tw_spine = 0.96
				_tw_head = 0.92
				_tw_arm_r = 0.92
				_tw_arm_l = 0.94
				_tw_leg_l = 0.96
				_tw_leg_r = 0.96
			elif ph == "active":
				out_blend_speed = 68.0
				var kick_u: float = clampf(ease_out, 0.0, 1.0)
				out_body_pos = Vector3(0.0, 0.0, lerpf(0.32, 0.38, kick_u))
				out_body_rot = Vector3(lerpf(-0.06, -0.12, kick_u), lerpf(0.12, 0.20, kick_u) * lk_sgn, lerpf(-0.06, -0.10, kick_u) * lk_sgn)
				out_body_scale = Vector3(0.96, 1.06, 0.98)
				_tgt_hips = Vector3(lerpf(-0.06, -0.12, kick_u), 0.14 * lk_sgn, -0.08 * lk_sgn)
				_tgt_spine = Vector3(lerpf(-0.08, -0.16, kick_u), 0.22 * lk_sgn, -0.08 * lk_sgn)
				_tgt_head = Vector3(lerpf(0.10, 0.18, kick_u), -0.26 * lk_sgn, 0.08 * lk_sgn)
				# Kicking foot slices forward into chest/chin on contact (-1.58 rad -> ~1.28m height & full forward leg reach!) then rises cleanly through jaw (~1.48m)!
				if use_left_lk:
					_tgt_th_r = Vector3(-0.22, 0.0, -0.14)
					_tgt_sn_r = Vector3(0.38, 0.0, 0.0)
					_tgt_ft_r = Vector3(-0.14, 0.0, 0.0)
					_tgt_th_l = Vector3(lerpf(-1.92, -2.10, kick_u), -0.08, 0.14)
					_tgt_sn_l = Vector3(0.08, 0.0, 0.0)
					_tgt_ft_l = Vector3(0.52, 0.0, 0.0)
					out_leg_ik_r = LEG_PLANT
				else:
					_tgt_th_l = Vector3(-0.22, 0.0, 0.14)
					_tgt_sn_l = Vector3(0.38, 0.0, 0.0)
					_tgt_ft_l = Vector3(-0.14, 0.0, 0.0)
					_tgt_th_r = Vector3(lerpf(-1.92, -2.10, kick_u), 0.08, -0.14)
					_tgt_sn_r = Vector3(0.08, 0.0, 0.0)
					_tgt_ft_r = Vector3(0.52, 0.0, 0.0)
					out_leg_ik_l = LEG_PLANT
				out_leg_ik_w = 1.0
				out_contact_fit = 1.0
				out_contact_fit_max = 0.72
				# Balanced martial-arts counter-arms (crisp silhouette, never falling backward!)
				_tgt_ua_l = Vector3(0.0, -0.36, -0.96)
				_tgt_fa_l = Vector3(0.0, -0.65, 0.0)
				_tgt_ua_r = Vector3(0.0, 0.36, 0.84)
				_tgt_fa_r = Vector3(0.0, 0.95, 0.0)
				_tw_hips = 0.96
				_tw_spine = 0.96
				_tw_head = 0.94
				_tw_leg_l = 0.98
				_tw_leg_r = 1.0
				_tw_arm_l = 0.92
				_tw_arm_r = 0.92
			else:
				# Natural knee-chambered downward set-down to grounded neutral stance!
				var rec_chamber: float = sin(p * PI)
				out_body_pos = Vector3(0.0, 0.0, lerpf(0.22, 0.0, p))
				out_body_rot = Vector3(lerpf(-0.12, 0.0, p), lerpf(0.16 * lk_sgn, 0.0, p), lerpf(-0.08 * lk_sgn, 0.0, p))
				if use_left_lk:
					_tgt_th_l = Vector3(lerpf(-1.65, -0.18, p), 0.0, lerpf(0.14, 0.0, p))
					_tgt_sn_l = Vector3(lerpf(0.32, 0.30, p) + rec_chamber * 0.65, 0.0, 0.0)
					out_leg_ik_r = LEG_PLANT
					out_leg_ik_l = LEG_PLANT if p > 0.65 else LEG_NONE
					_tw_leg_l = 0.94 * (1.0 - p * 0.55)
				else:
					_tgt_th_r = Vector3(lerpf(-1.65, -0.18, p), 0.0, lerpf(-0.14, 0.0, p))
					_tgt_sn_r = Vector3(lerpf(0.32, 0.30, p) + rec_chamber * 0.65, 0.0, 0.0)
					out_leg_ik_l = LEG_PLANT
					out_leg_ik_r = LEG_PLANT if p > 0.65 else LEG_NONE
					_tw_leg_r = 0.94 * (1.0 - p * 0.55)
				out_leg_ik_w = 1.0 - p * 0.5
				_tgt_spine = Vector3(lerpf(-0.14, 0.04, p), lerpf(0.16 * lk_sgn, 0.0, p), 0.0)
				_tw_spine = 0.80 * (1.0 - p * 0.65)

		"aqua_rising_launch":
			# GetAmped Aqua Gear / Juri Tensenrin unmistakable rising corkscrew high-kick air-launcher!
			if ph == "windup":
				out_body_pos = Vector3(0.0, -0.12, -0.06)
				out_body_rot = Vector3(0.20, -0.42, 0.0)
				out_body_scale = Vector3(1.12, 0.84, 1.10)
				_tgt_hips = Vector3(0.22, -0.34, 0.0)
				_tgt_spine = Vector3(0.38, -0.48, 0.0)
				_tgt_head = Vector3(-0.30, 0.60, 0.0)
				_tgt_ua_r = Vector3(0.0, -0.25, 1.05)
				_tgt_fa_r = Vector3(0.0, 1.48, 0.0)
				_tgt_ua_l = Vector3(0.0, -1.08, -0.45)
				_tgt_fa_l = Vector3(0.0, -1.42, 0.0)
				_tgt_th_l = Vector3(-0.82, 0.0, 0.14)
				_tgt_sn_l = Vector3(1.48, 0.0, 0.0)
				_tgt_ft_l = Vector3(-0.56, 0.0, 0.0)
				_tgt_th_r = Vector3(-0.68, 0.0, -0.18)
				_tgt_sn_r = Vector3(1.38, 0.0, 0.0)
				_tgt_ft_r = Vector3(-0.48, 0.0, 0.0)
				_tw_hips = 0.94
				_tw_spine = 0.96
				_tw_head = 0.92
				_tw_arm_r = 0.94
				_tw_arm_l = 0.94
				_tw_leg_l = 0.96
				_tw_leg_r = 0.96
			elif ph == "active":
				out_blend_speed = 64.0
				var aq_u: float = clampf(0.58 + ease_out * 0.42, 0.0, 1.0)
				out_body_pos = Vector3(0.0, lerpf(0.20, 0.56, aq_u), 0.22)
				out_body_rot = Vector3(-0.28, lerpf(-0.42, TAU - 0.32, aq_u), -0.30)
				out_body_scale = Vector3(0.88, 1.22, 0.88)
				_tgt_hips = Vector3(-0.24, 0.18, -0.24)
				_tgt_spine = Vector3(-0.32, 0.28, -0.26)
				_tgt_head = Vector3(-0.18, -0.34, 0.26)
				_tgt_th_r = Vector3(lerpf(-1.68, -2.20, aq_u), 0.20, -0.36)
				_tgt_sn_r = Vector3(0.06, 0.0, 0.0)
				_tgt_ft_r = Vector3(0.55, 0.0, 0.0)
				_tgt_th_l = Vector3(-0.68, 0.0, 0.22)
				_tgt_sn_l = Vector3(1.52, 0.0, 0.0)
				_tgt_sh_r = Vector3(0.0, 0.14, -0.24)
				_tgt_ua_r = Vector3(0.0, 0.42, -1.28)
				_tgt_fa_r = Vector3(0.0, 0.35, 0.0)
				_tgt_ua_l = Vector3(0.0, 0.48, -0.45)
				_tgt_fa_l = Vector3(0.0, -0.55, 0.0)
				_tw_hips = 0.96
				_tw_spine = 0.96
				_tw_head = 0.92
				_tw_leg_r = 1.0
				_tw_leg_l = 0.96
				_tw_arm_r = 0.96
				_tw_arm_l = 0.94
			else:
				out_body_pos = Vector3(0.0, lerpf(0.36, 0.0, p), lerpf(0.14, 0.0, p))
				out_body_rot = Vector3(lerpf(-0.18, 0.0, p), lerpf(-0.22, 0.0, p), lerpf(-0.16, 0.0, p))
				_tgt_th_r = Vector3(lerpf(-1.45, -0.22, p), 0.0, lerpf(-0.22, 0.0, p))
				_tgt_sn_r = Vector3(lerpf(0.55, 0.35, p), 0.0, 0.0)
				_tw_leg_r = 0.88 * (1.0 - p * 0.65)
				_tw_spine = 0.72 * (1.0 - p * 0.65)

		"savage_ground_slam":
			# Lost Saga Savage Berserker D-hold: grounded upright overhead hoist (ZERO awkward backward limbo bend!) -> instant frame-1 crushing ground-smash!
			if ph == "windup":
				var lift_u: float = clampf(p * 1.45, 0.30, 1.0)
				out_body_pos = Vector3(0.0, 0.06 * lift_u, -0.10)
				out_body_rot = Vector3(-0.05 * lift_u, 0.0, 0.0)
				out_body_scale = Vector3(1.06, 0.96 + 0.08 * lift_u, 1.06)
				_tgt_hips = Vector3(-0.04, 0.0, 0.0)
				_tgt_spine = Vector3(-0.14 * lift_u, 0.0, 0.0)
				_tgt_head = Vector3(0.12, 0.0, 0.0)
				_tgt_sh_r = Vector3(0.0, -0.12, -0.44)
				_tgt_ua_r = Vector3(0.0, 0.26, -1.78)
				_tgt_fa_r = Vector3(0.0, 0.48, -0.18)
				if weapon_archetype in SWORD_ARCHETYPES:
					_tgt_hand_r = Vector3(-0.38, 0.0, 0.0)
				_tgt_sh_l = Vector3(0.0, 0.12, 0.44)
				_tgt_ua_l = Vector3(0.0, -0.26, 1.78)
				_tgt_fa_l = Vector3(0.0, -0.48, 0.18)
				# Wide braced power-squat feet planted solid on floor!
				_tgt_th_l = Vector3(-0.46, 0.0, 0.22)
				_tgt_sn_l = Vector3(0.84, 0.0, 0.0)
				_tgt_ft_l = Vector3(-0.36, 0.0, 0.0)
				_tgt_th_r = Vector3(-0.42, 0.0, -0.22)
				_tgt_sn_r = Vector3(0.78, 0.0, 0.0)
				_tgt_ft_r = Vector3(-0.34, 0.0, 0.0)
				out_leg_ik_l = LEG_PLANT
				out_leg_ik_r = LEG_PLANT
				out_leg_ik_w = 0.95
				_tw_hips = 0.94
				_tw_spine = 0.98
				_tw_head = 0.92
				_tw_arm_r = 1.0
				_tw_arm_l = 1.0
				_tw_leg_l = 0.92
				_tw_leg_r = 0.92
			elif ph == "active":
				out_blend_speed = 68.0
				# Snap directly to crushing floor-impact apex on frame 1 so hitstop freezes at peak ground-smash silhouette!
				var slam_t: float = clampf(0.76 + p * 1.24, 0.0, 1.0)
				var impact_sq: float = clampf(0.68 + p * 1.32, 0.0, 1.0)
				out_body_pos = Vector3(0.0, lerpf(0.04, -0.06, slam_t), lerpf(0.12, 0.24, slam_t))
				out_body_rot = Vector3(lerpf(0.24, 0.34, slam_t), 0.0, 0.0)
				out_body_scale = Vector3(
					lerpf(1.00, 1.18, impact_sq),
					lerpf(1.02, 0.82, impact_sq),
					lerpf(1.00, 1.16, impact_sq)
				)
				_tgt_hips = Vector3(0.22 * slam_t, 0.0, 0.0)
				_tgt_spine = Vector3(lerpf(0.48, 0.64, slam_t), 0.0, 0.0)
				_tgt_head = Vector3(lerpf(-0.24, -0.40, slam_t), 0.0, 0.0)
				var arm_y: float = lerpf(0.96, 1.44, slam_t)
				var arm_z: float = lerpf(0.24, 0.80, slam_t)
				_tgt_sh_r = Vector3(0.0, 0.20 * slam_t, 0.26 * slam_t)
				_tgt_ua_r = Vector3(0.0, arm_y, arm_z)
				_tgt_fa_r = Vector3(0.0, 0.14, 0.0)
				if weapon_archetype in SWORD_ARCHETYPES:
					_tgt_hand_r = Vector3(lerpf(0.22, 0.48, slam_t), 0.0, 0.0)
				_tgt_sh_l = Vector3(0.0, -0.20 * slam_t, -0.26 * slam_t)
				_tgt_ua_l = Vector3(0.0, -arm_y, -arm_z)
				_tgt_fa_l = Vector3(0.0, -0.14, 0.0)
				_tgt_th_l = Vector3(-0.62, 0.0, 0.22)
				_tgt_sn_l = Vector3(1.04, 0.0, 0.0)
				_tgt_ft_l = Vector3(-0.42, 0.0, 0.0)
				_tgt_th_r = Vector3(0.22, 0.0, -0.22)
				_tgt_sn_r = Vector3(0.44, 0.0, 0.0)
				out_leg_ik_l = LEG_PLANT
				out_leg_ik_r = LEG_PLANT
				out_leg_ik_w = 1.0
				_tw_hips = 0.96
				_tw_spine = 1.0
				_tw_head = 0.94
				_tw_arm_r = 1.0
				_tw_arm_l = 1.0
				_tw_leg_l = 0.94
				_tw_leg_r = 0.94
			else:
				out_body_pos = Vector3(0.0, 0.0, lerpf(0.22, 0.0, p))
				out_body_rot = Vector3(lerpf(0.30, 0.0, p), 0.0, 0.0)
				out_body_scale = Vector3.ONE.lerp(Vector3(1.14, 0.84, 1.14), 1.0 - p)
				out_leg_ik_l = LEG_PLANT
				out_leg_ik_r = LEG_PLANT
				out_leg_ik_w = 1.0 - p
				_tgt_hips = Vector3(lerpf(0.24, 0.0, p), 0.0, 0.0)
				_tgt_spine = Vector3(lerpf(0.68, 0.06, p), 0.0, 0.0)
				_tgt_ua_r = Vector3(0.0, lerpf(1.40, 0.45, p), lerpf(0.76, 0.85, p))
				_tgt_ua_l = Vector3(0.0, lerpf(-1.40, -0.45, p), lerpf(-0.76, -0.85, p))
				_tgt_th_l = Vector3(lerpf(-0.72, -0.24, p), 0.0, 0.20 * (1.0 - p))
				_tgt_sn_l = Vector3(lerpf(1.18, 0.40, p), 0.0, 0.0)
				_tw_hips = 0.90 * (1.0 - p * 0.6)
				_tw_spine = 0.95 * (1.0 - p * 0.6)
				_tw_arm_r = 0.95 * (1.0 - p * 0.6)
				_tw_arm_l = 0.95 * (1.0 - p * 0.6)
				_tw_leg_l = 0.88 * (1.0 - p * 0.6)

		"bounce_axe_slam":
			# UFC Balanced unmistakable overhead axe-kick (bare fist) OR Helm-Splitter vertical sword chop (blade_sword) -> Ground Bounce!
			var is_sword_chop: bool = (weapon_archetype in SWORD_ARCHETYPES)
			if ph == "windup":
				out_body_pos = Vector3(0.0, 0.24 * clampf(p * 1.4, 0.25, 1.0), -0.06)
				out_body_rot = Vector3(-0.18, -0.14, -0.06 if is_sword_chop else -0.10)
				out_body_scale = Vector3(0.94, 1.12, 0.94)
				_tgt_hips = Vector3(-0.14, 0.0, -0.04 if is_sword_chop else -0.10)
				_tgt_spine = Vector3(-0.26, -0.18, -0.04 if is_sword_chop else -0.08)
				_tgt_head = Vector3(0.16, 0.20, 0.04 if is_sword_chop else 0.08)
				if is_sword_chop:
					# Clean grounded/hop Helm-Splitter overhead sword hoist (NO high axe-kick foot!)
					_tgt_th_r = Vector3(-0.56, 0.0, -0.16)
					_tgt_sn_r = Vector3(1.10, 0.0, 0.0)
					_tgt_th_l = Vector3(-0.52, 0.0, 0.16)
					_tgt_sn_l = Vector3(1.02, 0.0, 0.0)
					_tgt_sh_r = Vector3(0.0, -0.10, -0.34)
					_tgt_ua_r = Vector3(0.0, 0.22, -1.72)
					_tgt_fa_r = Vector3(0.0, 0.44, -0.14)
					_tgt_hand_r = Vector3(-0.36, 0.0, 0.0)
					_tgt_sh_l = Vector3(0.0, 0.10, 0.30)
					_tgt_ua_l = Vector3(0.0, -0.26, 1.56)
					_tgt_fa_l = Vector3(0.0, -0.48, 0.14)
				else:
					_tgt_th_r = Vector3(-2.06, 0.08, -0.18)
					_tgt_sn_r = Vector3(0.16, 0.0, 0.0)
					_tgt_ft_r = Vector3(0.45, 0.0, 0.0)
					_tgt_th_l = Vector3(-0.36, 0.0, 0.14)
					_tgt_sn_l = Vector3(0.68, 0.0, 0.0)
					_tgt_ua_r = Vector3(0.0, 0.24, -1.52)
					_tgt_fa_r = Vector3(0.0, 0.42, 0.0)
					_tgt_ua_l = Vector3(0.0, -1.08, -0.42)
					_tgt_fa_l = Vector3(0.0, -1.15, 0.0)
				_tw_hips = 0.92
				_tw_spine = 0.95
				_tw_head = 0.90
				_tw_leg_r = 1.0
				_tw_leg_l = 0.88
				_tw_arm_r = 0.98
				_tw_arm_l = 0.94
			elif ph == "active":
				out_blend_speed = 66.0
				var drop_t: float = clampf(0.76 + p * 1.24, 0.0, 1.0)
				out_body_pos = Vector3(0.0, lerpf(0.14, -0.01, drop_t), lerpf(0.18, 0.36, drop_t))
				out_body_rot = Vector3(lerpf(-0.10, 0.26, drop_t), 0.12, 0.0)
				out_body_scale = Vector3(lerpf(0.94, 1.16, drop_t), lerpf(1.10, 0.84, drop_t), lerpf(0.94, 1.16, drop_t))
				_tgt_hips = Vector3(0.18 * drop_t, 0.12, 0.0)
				_tgt_spine = Vector3(lerpf(-0.14, 0.52, drop_t), 0.20, 0.0)
				_tgt_head = Vector3(-0.26 * drop_t, -0.22, 0.0)
				if is_sword_chop:
					_tgt_th_l = Vector3(-0.66, 0.0, 0.16)
					_tgt_sn_l = Vector3(1.10, 0.0, 0.0)
					_tgt_th_r = Vector3(0.42, 0.0, -0.16)
					_tgt_sn_r = Vector3(0.46, 0.0, 0.0)
					_tgt_ua_r = Vector3(0.0, lerpf(0.55, 1.38, drop_t), lerpf(-1.35, 0.72, drop_t))
					_tgt_fa_r = Vector3(0.0, 0.14, 0.0)
					_tgt_hand_r = Vector3(lerpf(-0.28, 0.48, drop_t), 0.0, 0.0)
					_tgt_ua_l = Vector3(0.0, -0.52, -0.82)
					_tgt_fa_l = Vector3(0.0, -1.25, 0.0)
				else:
					_tgt_th_r = Vector3(lerpf(-1.95, -0.58, drop_t), 0.04, -0.10)
					_tgt_sn_r = Vector3(lerpf(0.10, 0.62, drop_t), 0.0, 0.0)
					_tgt_th_l = Vector3(0.32, 0.0, 0.12)
					_tgt_sn_l = Vector3(0.42, 0.0, 0.0)
					_tgt_ua_r = Vector3(0.0, lerpf(0.55, 1.32, drop_t), lerpf(-1.15, 0.62, drop_t))
					_tgt_fa_r = Vector3(0.0, 0.16, 0.0)
					_tgt_ua_l = Vector3(0.0, -0.45, -0.78)
					_tgt_fa_l = Vector3(0.0, -1.35, 0.0)
				_tw_hips = 0.94
				_tw_spine = 0.98
				_tw_head = 0.90
				_tw_leg_r = 1.0
				_tw_leg_l = 0.88
				_tw_arm_r = 0.98
				_tw_arm_l = 0.88
			else:
				out_body_pos = Vector3(0.0, 0.0, lerpf(0.26, 0.0, p))
				out_body_rot = Vector3(lerpf(0.22, 0.0, p), lerpf(0.10, 0.0, p), 0.0)
				out_body_scale = Vector3.ONE.lerp(Vector3(1.10, 0.90, 1.10), 1.0 - p)
				_tgt_spine = Vector3(lerpf(0.44, 0.06, p), 0.0, 0.0)
				_tgt_ua_r = Vector3(0.0, lerpf(1.22, 0.45, p), lerpf(0.56, 0.85, p))
				_tw_spine = 0.84 * (1.0 - p * 0.65)
				_tw_arm_r = 0.86 * (1.0 - p * 0.65)

		"uppercut_launch":
			if ph == "windup":
				# Deep coil -Y crouching down cleanly without sinking feet underground
				out_body_pos = Vector3(0.0, -0.10, -0.06)
				out_body_rot.x = 0.14
				out_body_scale = Vector3(1.10, 0.90, 1.08)
				_tgt_hips = Vector3(0.20, -0.32, 0.0)
				_tgt_spine = Vector3(0.36, -0.52, 0.0)
				_tgt_head = Vector3(-0.26, 0.50, 0.0)
				_tgt_ua_r = Vector3(0.0, 0.25, 1.15)
				_tgt_fa_r = Vector3(0.0, 1.55, 0.0)
				_tgt_ua_l = Vector3(0.0, -0.88, -0.58)
				_tgt_fa_l = Vector3(0.0, -1.45, 0.0)
				_tgt_th_l = Vector3(-0.68, 0.0, 0.12)
				_tgt_sn_l = Vector3(1.28, 0.0, 0.0)
				_tgt_th_r = Vector3(-0.68, 0.0, -0.12)
				_tgt_sn_r = Vector3(1.28, 0.0, 0.0)
				_tw_hips = 0.86
				_tw_spine = 0.94
				_tw_head = 0.86
				_tw_arm_r = 0.96
				_tw_arm_l = 0.86
				_tw_leg_l = 0.88
				_tw_leg_r = 0.88
			elif ph == "active":
				# Rising +Y skyward uppercut punching forward & up (+Z/+Y)
				out_body_pos = Vector3(0.0, lerpf(0.18, 0.30, ease_out), 0.22)
				out_body_rot.x = 0.06
				out_body_scale = Vector3(0.92, 1.16, 0.94)
				_tgt_hips = Vector3(-0.08, 0.32, 0.0)
				_tgt_spine = Vector3(-0.14, 0.56, 0.0)
				_tgt_head = Vector3(-0.24, -0.58, 0.0)
				_tgt_sh_r = Vector3(0.0, 0.20, -0.22)
				_tgt_ua_r = Vector3(0.0, 0.49, -1.05)
				_tgt_fa_r = Vector3(0.0, 0.42, -0.16)
				_tgt_ua_l = Vector3(0.0, -0.35, -0.78)
				_tgt_fa_l = Vector3(0.0, -1.45, 0.0)
				_tgt_th_r = Vector3(-1.18, 0.0, -0.08)
				_tgt_sn_r = Vector3(1.42, 0.0, 0.0)
				_tgt_th_l = Vector3(0.28, 0.0, 0.08)
				_tgt_sn_l = Vector3(0.24, 0.0, 0.0)
				_tw_hips = 0.88
				_tw_spine = 0.96
				_tw_head = 0.86
				_tw_arm_r = 0.98
				_tw_arm_l = 0.88
				_tw_leg_r = 0.94
				_tw_leg_l = 0.82
			else:
				out_body_pos = Vector3(0.0, lerpf(0.18, 0.0, p), lerpf(0.16, 0.0, p))
				_tgt_spine = Vector3(lerpf(-0.12, 0.05, p), lerpf(0.42, 0.0, p), 0.0)
				_tgt_ua_r = Vector3(0.0, 0.45, lerpf(-0.90, 0.65, p))
				_tgt_fa_r = Vector3(0.0, lerpf(0.65, 1.45, p), 0.0)
				_tw_spine = 0.68 * (1.0 - p * 0.65)
				_tw_arm_r = 0.72 * (1.0 - p * 0.65)

		"body_hook_left":
			# Contract HIT-02: Crouched rib/liver-height horizontal left body hook (BOTH feet planted, ZERO head/torso overlap!)
			if ph == "windup":
				out_body_pos = Vector3(0.0, -0.15, -0.05)
				out_body_rot = Vector3(0.10, 0.28, 0.04)
				out_body_scale = Vector3(1.05, 0.93, 1.04)
				_tgt_hips_y_offset = -0.05
				_tgt_hips = Vector3(0.08, 0.30, 0.0)
				_tgt_spine = Vector3(0.16, 0.48, 0.06)
				_tgt_head = Vector3(-0.10, -0.52, 0.0)
				_tgt_sh_l = Vector3(0.0, 0.22, -0.12)
				_tgt_ua_l = Vector3(0.0, -0.52, -1.02)
				_tgt_fa_l = Vector3(0.0, -1.58, 0.0)
				_tgt_ua_r = Vector3(0.0, 0.94, 0.72)
				_tgt_fa_r = Vector3(0.0, 1.90, 0.0)
				_tgt_th_l = Vector3(-0.48, 0.0, 0.14)
				_tgt_sn_l = Vector3(0.84, 0.0, 0.0)
				_tgt_th_r = Vector3(-0.24, 0.0, -0.14)
				_tgt_sn_r = Vector3(0.62, 0.0, 0.0)
				out_leg_ik_l = LEG_PLANT
				out_leg_ik_r = LEG_PLANT
				out_leg_ik_w = 0.95
				_tw_hips = 0.88
				_tw_spine = 0.94
				_tw_head = 0.90
				_tw_arm_l = 0.98
				_tw_arm_r = 0.90
				_tw_leg_l = 0.90
				_tw_leg_r = 0.90
			elif ph == "active":
				out_blend_speed = 64.0
				out_body_pos = Vector3(0.0, -0.16, 0.16)
				out_body_rot = Vector3(0.09, -0.26, -0.05)
				out_body_scale = Vector3(0.98, 0.98, 1.08)
				_tgt_hips_y_offset = -0.06
				_tgt_hips = Vector3(0.08, -0.30, 0.0)
				_tgt_spine = Vector3(0.16, -0.58, -0.06)
				_tgt_head = Vector3(-0.10, 0.62, 0.0)
				# Left fist digs horizontally into liver/abdomen while head/chest stay upright behind (zero torso penetration!)
				_tgt_sh_l = Vector3(0.0, -0.28, -0.08)
				_tgt_ua_l = Vector3(0.16, -1.06, -0.32)
				_tgt_fa_l = Vector3(0.0, -1.00, 0.0)
				_tgt_ua_r = Vector3(0.0, 0.96, 0.78)
				_tgt_fa_r = Vector3(0.0, 1.94, 0.0)
				_tgt_th_l = Vector3(-0.52, 0.0, 0.14)
				_tgt_sn_l = Vector3(0.90, 0.0, 0.0)
				_tgt_ft_l = Vector3(-0.36, 0.0, 0.0)
				_tgt_th_r = Vector3(-0.16, 0.0, -0.14)
				_tgt_sn_r = Vector3(0.56, 0.0, 0.0)
				_tgt_ft_r = Vector3(-0.34, 0.0, 0.0)
				out_leg_ik_l = LEG_PLANT
				out_leg_ik_r = LEG_PLANT
				out_leg_ik_w = 1.0
				out_contact_fit = 0.78
				out_contact_fit_max = 0.28
				_tw_hips = 0.92
				_tw_spine = 0.98
				_tw_head = 0.92
				_tw_arm_l = 0.99
				_tw_arm_r = 0.92
				_tw_leg_l = 0.94
				_tw_leg_r = 0.94
			else:
				out_body_pos = Vector3(0.0, lerpf(-0.14, 0.0, p), lerpf(0.14, 0.0, p))
				out_body_rot = Vector3(lerpf(0.08, 0.0, p), lerpf(-0.22, 0.0, p), 0.0)
				_tgt_hips_y_offset = lerpf(-0.05, 0.0, p)
				_tgt_spine = Vector3(lerpf(0.14, 0.04, p), lerpf(-0.46, 0.0, p), 0.0)
				_tgt_ua_l = Vector3(0.0, lerpf(-1.00, -0.82, p), lerpf(-0.36, -0.75, p))
				_tgt_fa_l = Vector3(0.0, lerpf(-1.05, -1.65, p), 0.0)
				out_leg_ik_l = LEG_PLANT
				out_leg_ik_r = LEG_PLANT
				out_leg_ik_w = 1.0 - p
				_tw_spine = 0.78 * (1.0 - p * 0.65)
				_tw_arm_l = 0.84 * (1.0 - p * 0.65)

		"roundhouse_kick":
			# Contract MOT-01: Active kicking leg ALWAYS driven by move's contact limb (emit_socket), NEVER hardcoded c2/c4 mismatch!
			var use_left_kick: bool = (active_contact_limb == "left_foot" or active_contact_limb == "left_knee")
			if active_contact_limb == "":
				use_left_kick = (attack_id == "c2")
			if attack_id == "air_c" and ph == "active":
				use_left_kick = (sin(t * 26.0) >= 0.0)
			var is_high_kick: bool = (active_hit_zone == "head" or attack_id == "c4" or attack_id == "air_c")
			var sgn: float = -1.0 if use_left_kick else 1.0
			if ph == "windup":
				out_body_pos = Vector3(0.0, -0.02, -0.04)
				out_body_rot = Vector3(0.0, 0.42 * sgn, -0.14 * sgn)
				_tgt_hips = Vector3(0.0, 0.30 * sgn, -0.15 * sgn)
				_tgt_spine = Vector3(0.06, 0.35 * sgn, -0.12 * sgn)
				_tgt_head = Vector3(0.0, -0.45 * sgn, 0.14 * sgn)
				if use_left_kick:
					_tgt_th_l = Vector3(-1.15, 0.0, 0.38)
					_tgt_sn_l = Vector3(1.78, 0.0, 0.0)
					_tgt_th_r = Vector3(-0.28, 0.0, -0.16)
					_tgt_sn_r = Vector3(0.52, 0.0, 0.0)
				else:
					_tgt_th_r = Vector3(-1.15, 0.0, -0.38)
					_tgt_sn_r = Vector3(1.78, 0.0, 0.0)
					_tgt_th_l = Vector3(-0.28, 0.0, 0.16)
					_tgt_sn_l = Vector3(0.52, 0.0, 0.0)
				_tgt_ua_l = Vector3(0.0, -1.05, -0.55)
				_tgt_fa_l = Vector3(0.0, -1.65, 0.0)
				_tgt_ua_r = Vector3(0.0, 0.85, 0.55)
				_tgt_fa_r = Vector3(0.0, 1.65, 0.0)
				_tw_hips = 0.84
				_tw_spine = 0.88
				_tw_head = 0.86
				_tw_leg_r = 0.96
				_tw_leg_l = 0.96
				_tw_arm_l = 0.86
				_tw_arm_r = 0.86
			elif ph == "active":
				# Full sideways lean + crisp high/mid sweeping whip of kicking leg!
				out_blend_speed = 48.0
				out_body_pos = Vector3(-0.04 * sgn, 0.10 if is_high_kick else 0.04, 0.24)
				out_body_rot = Vector3(-0.12 if is_high_kick else 0.04, 0.58 * sgn, -0.44 * sgn)
				out_body_scale = Vector3(1.04, 0.98, 1.12)
				_tgt_hips = Vector3(-0.18 if is_high_kick else -0.08, 0.26 * sgn, -0.34 * sgn)
				_tgt_spine = Vector3(-0.14 if is_high_kick else -0.04, 0.42 * sgn, -0.32 * sgn)
				_tgt_head = Vector3(0.10, -0.78 * sgn, 0.42 * sgn)
				var kick_pitch: float = -1.62 if is_high_kick else -1.32
				var sweep_y: float = lerpf(-0.12, 0.48, ease_out) * sgn
				var sweep_z: float = lerpf(-1.08, -0.46, ease_out) * sgn
				var knee_ext: float = lerpf(0.42, 0.05, clampf(p * 2.4, 0.0, 1.0))
				if use_left_kick:
					_tgt_th_l = Vector3(kick_pitch, sweep_y, sweep_z)
					_tgt_sn_l = Vector3(knee_ext, 0.0, 0.0)
					_tgt_ft_l = Vector3(0.46, 0.0, 0.0)
					_tgt_th_r = Vector3(0.18, 0.0, -0.34)
					_tgt_sn_r = Vector3(0.24, 0.0, 0.0)
				else:
					_tgt_th_r = Vector3(kick_pitch, sweep_y, sweep_z)
					_tgt_sn_r = Vector3(knee_ext, 0.0, 0.0)
					_tgt_ft_r = Vector3(0.46, 0.0, 0.0)
					_tgt_th_l = Vector3(0.18, 0.0, 0.34)
					_tgt_sn_l = Vector3(0.24, 0.0, 0.0)
				_tgt_ua_l = Vector3(0.0, -0.95, -0.52)
				_tgt_fa_l = Vector3(0.0, -1.75, 0.0)
				_tgt_ua_r = Vector3(0.0, 0.35, 0.78)
				_tgt_fa_r = Vector3(0.0, 1.58, 0.0)
				_tw_hips = 0.94
				_tw_spine = 0.92
				_tw_head = 0.94
				_tw_leg_r = 1.0
				_tw_leg_l = 1.0
				_tw_arm_l = 0.88
				_tw_arm_r = 0.88
			else:
				out_body_pos = Vector3(0.0, lerpf(0.06, 0.0, p), lerpf(0.16, 0.0, p))
				out_body_rot = Vector3(lerpf(-0.08, 0.0, p), lerpf(0.36 * sgn, 0.0, p), lerpf(-0.28 * sgn, 0.0, p))
				if use_left_kick:
					_tgt_th_l = Vector3(lerpf(-1.15, -0.15, p), 0.0, lerpf(0.45, 0.0, p))
					_tgt_sn_l = Vector3(lerpf(1.35, 0.25, p), 0.0, 0.0)
					_tw_leg_l = 0.88 * (1.0 - p * 0.7)
				else:
					_tgt_th_r = Vector3(lerpf(-1.15, -0.15, p), 0.0, lerpf(-0.45, 0.0, p))
					_tgt_sn_r = Vector3(lerpf(1.35, 0.25, p), 0.0, 0.0)
					_tw_leg_r = 0.88 * (1.0 - p * 0.7)
				_tw_hips = 0.65 * (1.0 - p * 0.7)

		"knee_strike":
			# Contract MOT-03 / P1-3: True Abdominal Muay-Thai Spear Knee Strike!
			# Upper torso leans back slightly as counterbalance while pelvis & bent thigh spear forward into abdomen (~0.84m gut height) — zero torso/head overlap!
			var use_left_knee: bool = (active_contact_limb == "left_knee" or active_contact_limb == "left_foot")
			var k_sgn: float = -1.0 if use_left_knee else 1.0
			if ph == "windup":
				out_body_pos = Vector3(0.0, -0.06, -0.08)
				out_body_rot = Vector3(-0.04, -0.18 * k_sgn, 0.0)
				_tgt_hips = Vector3(0.04, -0.16 * k_sgn, 0.0)
				_tgt_spine = Vector3(0.06, -0.18 * k_sgn, 0.0)
				_tgt_head = Vector3(-0.04, 0.22 * k_sgn, 0.0)
				if use_left_knee:
					_tgt_th_l = Vector3(0.22, 0.0, 0.14)
					_tgt_sn_l = Vector3(1.92, 0.0, 0.0)
					_tgt_th_r = Vector3(-0.34, 0.0, -0.12)
					_tgt_sn_r = Vector3(0.66, 0.0, 0.0)
					out_leg_ik_r = LEG_PLANT
				else:
					_tgt_th_r = Vector3(0.22, 0.0, -0.14)
					_tgt_sn_r = Vector3(1.92, 0.0, 0.0)
					_tgt_th_l = Vector3(-0.34, 0.0, 0.12)
					_tgt_sn_l = Vector3(0.66, 0.0, 0.0)
					out_leg_ik_l = LEG_PLANT
				out_leg_ik_w = 0.90
				# Muay Thai guard hands poised at chest height before pulling into knee drive
				_tgt_ua_l = Vector3(0.0, -0.86, -0.34)
				_tgt_fa_l = Vector3(0.0, -1.18, 0.0)
				_tgt_ua_r = Vector3(0.0, 0.86, 0.34)
				_tgt_fa_r = Vector3(0.0, 1.18, 0.0)
				_tw_hips = 0.88
				_tw_spine = 0.90
				_tw_head = 0.86
				_tw_leg_r = 0.98
				_tw_leg_l = 0.98
				_tw_arm_l = 0.88
				_tw_arm_r = 0.88
			elif ph == "active":
				out_blend_speed = 66.0
				out_body_pos = Vector3(0.0, -0.06, 0.32)
				out_body_rot = Vector3(-0.20, 0.16 * k_sgn, 0.04 * k_sgn)
				out_body_scale = Vector3(0.98, 1.02, 1.06)
				_tgt_hips_y_offset = -0.05
				_tgt_hips = Vector3(-0.10, 0.24 * k_sgn, 0.0)
				_tgt_spine = Vector3(-0.22, 0.16 * k_sgn, 0.0)
				_tgt_head = Vector3(0.14, -0.20 * k_sgn, 0.0)
				if use_left_knee:
					_tgt_th_l = Vector3(-1.28, 0.05, 0.08)
					_tgt_sn_l = Vector3(1.98, 0.0, 0.0)
					_tgt_ft_l = Vector3(0.42, 0.0, 0.0)
					_tgt_th_r = Vector3(-0.20, 0.0, -0.14)
					_tgt_sn_r = Vector3(0.38, 0.0, 0.0)
					out_leg_ik_r = LEG_PLANT
				else:
					_tgt_th_r = Vector3(-1.28, -0.05, -0.08)
					_tgt_sn_r = Vector3(1.98, 0.0, 0.0)
					_tgt_ft_r = Vector3(0.42, 0.0, 0.0)
					_tgt_th_l = Vector3(-0.20, 0.0, 0.14)
					_tgt_sn_l = Vector3(0.38, 0.0, 0.0)
					out_leg_ik_l = LEG_PLANT
				out_leg_ik_w = 1.0
				out_contact_fit = 0.96
				out_contact_fit_max = 0.56
				# Hands pull sharply downward-back beside hips in Muay Thai spear-knee counterbalance!
				_tgt_ua_l = Vector3(0.0, -0.52, -0.88)
				_tgt_fa_l = Vector3(0.0, -1.62, 0.0)
				_tgt_ua_r = Vector3(0.0, 0.52, 0.88)
				_tgt_fa_r = Vector3(0.0, 1.62, 0.0)
				_tw_hips = 0.96
				_tw_spine = 0.96
				_tw_head = 0.92
				_tw_leg_r = 1.0
				_tw_leg_l = 1.0
				_tw_arm_l = 0.92
				_tw_arm_r = 0.92
			else:
				out_body_pos = Vector3(0.0, lerpf(-0.04, 0.0, p), lerpf(0.08, 0.0, p))
				out_body_rot = Vector3(lerpf(-0.12, 0.0, p), lerpf(0.12 * k_sgn, 0.0, p), 0.0)
				_tgt_hips_y_offset = lerpf(-0.04, 0.0, p)
				_tgt_spine = Vector3(lerpf(-0.10, 0.0, p), lerpf(0.10 * k_sgn, 0.0, p), 0.0)
				_tw_spine = 0.72 * (1.0 - p * 0.65)
				if use_left_knee:
					_tgt_th_l = Vector3(lerpf(-1.20, -0.14, p), 0.0, lerpf(0.08, 0.0, p))
					_tgt_sn_l = Vector3(lerpf(1.75, 0.24, p), 0.0, 0.0)
					out_leg_ik_r = LEG_PLANT
					_tw_leg_l = 0.92 * (1.0 - p * 0.65)
				else:
					_tgt_th_r = Vector3(lerpf(-1.20, -0.14, p), 0.0, lerpf(-0.08, 0.0, p))
					_tgt_sn_r = Vector3(lerpf(1.75, 0.24, p), 0.0, 0.0)
					out_leg_ik_l = LEG_PLANT
					_tw_leg_r = 0.92 * (1.0 - p * 0.65)
				out_leg_ik_w = 1.0 - p
				_tw_hips = 0.72 * (1.0 - p * 0.65)

		"low_sweep_kick":
			# Contract MOT-02: True Crouched Ankle-Sweep Silhouette!
			# Deep pelvis drop (-0.42m total), supporting leg squatted on ball-of-foot pivot, socket foot extended FAR FORWARD skimming low (~0.095m < support ankle!)
			var use_left_sw: bool = (active_contact_limb == "left_foot" or active_contact_limb == "left_knee")
			var sw_sgn: float = -1.0 if use_left_sw else 1.0
			if ph == "windup":
				out_body_pos = Vector3(0.0, -0.24, -0.05)
				out_body_rot = Vector3(0.14, 0.30 * sw_sgn, -0.08 * sw_sgn)
				_tgt_hips_y_offset = -0.14
				_tgt_hips = Vector3(0.12, 0.24 * sw_sgn, 0.0)
				_tgt_spine = Vector3(0.26, 0.34 * sw_sgn, 0.0)
				_tgt_head = Vector3(-0.22, -0.40 * sw_sgn, 0.0)
				if use_left_sw:
					_tgt_th_l = Vector3(-0.78, -0.24, 0.32)
					_tgt_sn_l = Vector3(1.12, 0.0, 0.0)
					_tgt_th_r = Vector3(-0.62, 0.14, -0.22)
					_tgt_sn_r = Vector3(1.42, 0.0, 0.0)
					out_leg_ik_l = LEG_HEIGHT
					out_leg_ik_h_l = 0.12
					out_leg_ik_r = LEG_PLANT
					out_leg_ik_h_r = 0.04
				else:
					_tgt_th_r = Vector3(-0.78, 0.24, -0.32)
					_tgt_sn_r = Vector3(1.12, 0.0, 0.0)
					_tgt_th_l = Vector3(-0.62, -0.14, 0.22)
					_tgt_sn_l = Vector3(1.42, 0.0, 0.0)
					out_leg_ik_r = LEG_HEIGHT
					out_leg_ik_h_r = 0.12
					out_leg_ik_l = LEG_PLANT
					out_leg_ik_h_l = 0.04
				out_leg_ik_w = 0.92
				_tgt_ua_l = Vector3(0.0, -0.85, -0.72)
				_tgt_fa_l = Vector3(0.0, -1.35, 0.0)
				_tgt_ua_r = Vector3(0.0, 0.85, 0.72)
				_tgt_fa_r = Vector3(0.0, 1.35, 0.0)
				_tw_hips = 0.94
				_tw_spine = 0.92
				_tw_head = 0.88
				_tw_leg_l = 0.98
				_tw_leg_r = 0.98
				_tw_arm_l = 0.86
				_tw_arm_r = 0.86
			elif ph == "active":
				out_blend_speed = 68.0
				var sw_u: float = clampf(0.62 + ease_out * 0.38, 0.0, 1.0)
				out_body_pos = Vector3(0.0, -0.22, 0.06)
				out_body_rot = Vector3(0.10, -0.24 * sw_sgn, -0.12 * sw_sgn)
				out_body_scale = Vector3(1.04, 0.94, 1.08)
				_tgt_hips_y_offset = -0.14
				_tgt_hips = Vector3(0.08, -0.20 * sw_sgn, -0.10 * sw_sgn)
				_tgt_spine = Vector3(0.24, -0.28 * sw_sgn, -0.10 * sw_sgn)
				_tgt_head = Vector3(-0.20, 0.38 * sw_sgn, 0.10 * sw_sgn)
				# Sweeping leg extends STRAIGHT FORWARD (-1.18 rad pitch, 0.05 shin) skimming ~0.095m above floor while supporting leg squats cleanly (~0.24m knee, ~0.18m ankle)!
				var low_yaw: float = lerpf(-0.24, 0.24, sw_u) * sw_sgn
				var low_z: float = lerpf(-0.22, -0.06, sw_u) * sw_sgn
				if use_left_sw:
					_tgt_th_l = Vector3(-1.18, low_yaw, -low_z)
					_tgt_sn_l = Vector3(0.05, 0.0, 0.0)
					_tgt_ft_l = Vector3(0.28, 0.0, 0.0)
					_tgt_th_r = Vector3(-0.56, 0.14, -0.24)
					_tgt_sn_r = Vector3(1.16, 0.0, 0.0)
					_tgt_ft_r = Vector3(-0.36, 0.0, 0.0)
					out_leg_ik_l = LEG_HEIGHT
					out_leg_ik_h_l = 0.092
					out_leg_ik_r = LEG_PLANT
					out_leg_ik_h_r = 0.052
					# Right hand braces low toward ground while left arm sweeps wide for balance!
					_tgt_ua_r = Vector3(0.18, 0.32, 1.12)
					_tgt_fa_r = Vector3(0.0, 0.42, 0.0)
					_tgt_ua_l = Vector3(0.0, -0.35, -0.82)
					_tgt_fa_l = Vector3(0.0, -0.95, 0.0)
				else:
					_tgt_th_r = Vector3(-1.18, low_yaw, low_z)
					_tgt_sn_r = Vector3(0.05, 0.0, 0.0)
					_tgt_ft_r = Vector3(0.28, 0.0, 0.0)
					_tgt_th_l = Vector3(-0.56, -0.14, 0.24)
					_tgt_sn_l = Vector3(1.16, 0.0, 0.0)
					_tgt_ft_l = Vector3(-0.36, 0.0, 0.0)
					out_leg_ik_r = LEG_HEIGHT
					out_leg_ik_h_r = 0.092
					out_leg_ik_l = LEG_PLANT
					out_leg_ik_h_l = 0.052
					_tgt_ua_l = Vector3(0.18, -0.32, -1.12)
					_tgt_fa_l = Vector3(0.0, -0.42, 0.0)
					_tgt_ua_r = Vector3(0.0, 0.35, 0.82)
					_tgt_fa_r = Vector3(0.0, 0.95, 0.0)
				out_leg_ik_w = 1.0
				out_contact_fit = 0.88
				out_contact_fit_max = 0.28
				_tw_hips = 0.98
				_tw_spine = 0.96
				_tw_head = 0.92
				_tw_leg_l = 1.0
				_tw_leg_r = 1.0
				_tw_arm_l = 0.92
				_tw_arm_r = 0.92
			else:
				out_body_pos = Vector3(0.0, lerpf(-0.24, 0.0, p), lerpf(0.22, 0.0, p))
				out_body_rot = Vector3(lerpf(0.12, 0.0, p), lerpf(-0.20 * sw_sgn, 0.0, p), lerpf(-0.12 * sw_sgn, 0.0, p))
				_tgt_hips_y_offset = lerpf(-0.14, 0.0, p)
				if use_left_sw:
					_tgt_th_l = Vector3(lerpf(-0.92, -0.16, p), 0.0, lerpf(0.18, 0.0, p))
					_tgt_sn_l = Vector3(lerpf(0.68, 0.26, p), 0.0, 0.0)
					_tw_leg_l = 0.92 * (1.0 - p * 0.65)
				else:
					_tgt_th_r = Vector3(lerpf(-0.92, -0.16, p), 0.0, lerpf(-0.18, 0.0, p))
					_tgt_sn_r = Vector3(lerpf(0.68, 0.26, p), 0.0, 0.0)
					_tw_leg_r = 0.92 * (1.0 - p * 0.65)
				out_leg_ik_l = LEG_PLANT
				out_leg_ik_r = LEG_PLANT
				out_leg_ik_w = 1.0 - p
				_tw_hips = 0.84 * (1.0 - p * 0.65)

		"spin_slash_360":
			if ph == "windup":
				out_body_pos = Vector3(0.0, -0.12, -0.05)
				out_body_rot = Vector3(0.10, 0.85, 0.0)
				out_body_scale = Vector3(1.06, 0.91, 1.06)
				_tgt_spine = Vector3(0.18, 0.56, 0.0)
				_tgt_ua_r = Vector3(0.0, 1.15, 0.35)
				_tgt_fa_r = Vector3(0.0, 1.10, 0.0)
				_tgt_ua_l = Vector3(0.0, -0.75, -0.45)
				_tgt_fa_l = Vector3(0.0, -1.25, 0.0)
				_tw_spine = 0.88
				_tw_arm_r = 0.92
				_tw_arm_l = 0.84
			elif ph == "active":
				out_blend_speed = 64.0
				out_body_pos = Vector3(0.0, 0.05, 0.30)
				# Full 360 degree whirlwind revolution!
				out_body_rot = Vector3(0.14, 0.85 - TAU * p, 0.0)
				out_body_scale = Vector3(1.08, 0.96, 1.08)
				_tgt_spine = Vector3(0.24, -0.48, 0.0)
				# Right sword arm extended horizontally outward for huge 360 slash arc
				_tgt_ua_r = Vector3(0.0, 0.22, 0.04)
				_tgt_fa_r = Vector3(0.0, 0.06, 0.0)
				_tgt_hand_r = Vector3(0.0, 0.25, 0.0)
				# Left arm swept wide opposite for balance / dual sword
				_tgt_ua_l = Vector3(0.0, -0.22, -0.06)
				_tgt_fa_l = Vector3(0.0, -0.10, 0.0)
				_tgt_th_l = Vector3(-0.35, 0.0, 0.28)
				_tgt_sn_l = Vector3(0.55, 0.0, 0.0)
				_tgt_th_r = Vector3(0.25, 0.0, -0.28)
				_tgt_sn_r = Vector3(0.45, 0.0, 0.0)
				_tw_spine = 0.92
				_tw_arm_r = 0.98
				_tw_arm_l = 0.94
				_tw_leg_l = 0.78
				_tw_leg_r = 0.78
			else:
				out_body_pos = Vector3(0.0, -0.04 * (1.0 - p), lerpf(0.22, 0.0, p))
				out_body_rot = Vector3(0.08 * (1.0 - p), lerpf(0.85, 0.0, p), 0.0)
				_tgt_spine = Vector3(0.12 * (1.0 - p), lerpf(-0.35, 0.0, p), 0.0)
				_tgt_ua_r = Vector3(0.0, 0.25, lerpf(0.10, 0.75, p))
				_tw_spine = 0.68 * (1.0 - p * 0.65)
				_tw_arm_r = 0.75 * (1.0 - p * 0.65)

		"iaido_draw_slash":
			if ph == "windup":
				# Deep crouched left-hip scabbard draw pose with grounded feet
				out_body_pos = Vector3(0.0, -0.10, -0.10)
				out_body_rot = Vector3(0.20, -0.14, 0.0)
				out_body_scale = Vector3(1.06, 0.92, 1.06)
				_tgt_hips = Vector3(0.18, 0.28, 0.0)
				_tgt_spine = Vector3(0.28, 0.48, 0.0)
				_tgt_head = Vector3(-0.28, -0.58, 0.0)
				_tgt_ua_r = Vector3(0.0, 1.12, 0.86)
				_tgt_fa_r = Vector3(0.0, 1.38, 0.0)
				_tgt_ua_l = Vector3(0.0, -0.58, -0.82)
				_tgt_fa_l = Vector3(0.0, -1.25, 0.0)
				_tgt_th_l = Vector3(-0.68, 0.0, 0.14)
				_tgt_sn_l = Vector3(1.26, 0.0, 0.0)
				_tgt_th_r = Vector3(-0.55, 0.0, -0.14)
				_tgt_sn_r = Vector3(1.12, 0.0, 0.0)
				_tw_hips = 0.88
				_tw_spine = 0.95
				_tw_head = 0.90
				_tw_arm_r = 0.96
				_tw_arm_l = 0.92
				_tw_leg_l = 0.88
				_tw_leg_r = 0.88
			elif ph == "active":
				# Explosive forward flash draw & diagonal upward-right slash across +Z front (frame-1 snap-through!)
				out_blend_speed = 66.0
				var sw_u: float = clampf(0.68 + ease_out * 0.32, 0.0, 1.0)
				out_body_pos = Vector3(0.0, -0.02, 0.42)
				out_body_rot = Vector3(0.16, 0.14, 0.0)
				out_body_scale = Vector3(0.95, 1.02, 1.16)
				_tgt_hips = Vector3(0.08, -0.22, 0.0)
				_tgt_spine = Vector3(0.18, -0.38, 0.0)
				_tgt_head = Vector3(-0.16, 0.48, 0.0)
				var slash_z: float = lerpf(0.45, -0.72, sw_u)
				var slash_y: float = lerpf(2.25, 1.28, sw_u)
				_tgt_ua_r = Vector3(0.0, slash_y, slash_z)
				_tgt_fa_r = Vector3(0.0, 0.10, 0.0)
				_tgt_ua_l = Vector3(0.0, -0.15, -0.78)
				_tgt_fa_l = Vector3(0.0, -0.85, 0.0)
				_tgt_th_l = Vector3(-0.58, 0.0, 0.12)
				_tgt_sn_l = Vector3(0.84, 0.0, 0.0)
				_tgt_th_r = Vector3(0.50, 0.0, -0.12)
				_tgt_sn_r = Vector3(0.36, 0.0, 0.0)
				_tw_hips = 0.90
				_tw_spine = 0.96
				_tw_head = 0.90
				_tw_arm_r = 0.98
				_tw_arm_l = 0.88
				_tw_leg_l = 0.84
				_tw_leg_r = 0.84
			else:
				# Zanshin blade-out cool finish returning to upright
				out_body_pos = Vector3(0.0, -0.01 * (1.0 - p), lerpf(0.32, 0.0, p))
				_tgt_spine = Vector3(0.12 * (1.0 - p), lerpf(-0.28, -0.05, p), 0.0)
				_tgt_ua_r = Vector3(0.0, lerpf(1.10, 0.55, p), lerpf(-0.55, 0.72, p))
				_tgt_fa_r = Vector3(0.0, lerpf(0.12, 1.15, p), 0.0)
				_tw_spine = 0.80 * (1.0 - p * 0.6)
				_tw_arm_r = 0.85 * (1.0 - p * 0.6)

		"sword_slash_right":
			# Crisp Lost Saga diagonal right-to-left sword cleave (upper-right -> lower-left across front!)
			if ph == "windup":
				out_body_pos = Vector3(0.0, -0.04, -0.08)
				out_body_rot = Vector3(0.06, -0.44, 0.0)
				out_body_scale = Vector3(1.06, 0.95, 1.05)
				_tgt_hips = Vector3(0.08, -0.34, 0.0)
				_tgt_spine = Vector3(0.10, -0.52, 0.0)
				_tgt_head = Vector3(-0.08, 0.68, 0.0)
				_tgt_ua_r = Vector3(0.0, -0.18, -0.96)
				_tgt_fa_r = Vector3(0.0, 1.12, 0.0)
				_tgt_hand_r = Vector3(0.28, 0.0, 0.0)
				_tgt_ua_l = Vector3(0.0, -0.92, -0.32)
				_tgt_fa_l = Vector3(0.0, -1.25, 0.0)
				_tgt_th_l = Vector3(-0.34, 0.0, 0.12)
				_tgt_sn_l = Vector3(0.62, 0.0, 0.0)
				_tgt_th_r = Vector3(0.22, 0.0, -0.12)
				_tgt_sn_r = Vector3(0.42, 0.0, 0.0)
				_tw_hips = 0.86
				_tw_spine = 0.94
				_tw_head = 0.90
				_tw_arm_r = 0.98
				_tw_arm_l = 0.88
				_tw_leg_l = 0.78
				_tw_leg_r = 0.78
			elif ph == "active":
				out_blend_speed = 66.0
				var sw_u: float = clampf(0.68 + ease_out * 0.32, 0.0, 1.0)
				out_body_pos = Vector3(0.0, -0.03, 0.36)
				out_body_rot = Vector3(0.18, 0.44, 0.0)
				out_body_scale = Vector3(0.94, 1.02, 1.15)
				_tgt_hips = Vector3(0.10, 0.38, 0.0)
				_tgt_spine = Vector3(0.24, 0.66, 0.0)
				_tgt_head = Vector3(-0.16, -0.82, 0.0)
				_tgt_ua_r = Vector3(0.0, lerpf(0.25, 1.88, sw_u), lerpf(-0.62, 0.56, sw_u))
				_tgt_fa_r = Vector3(0.0, 0.10, 0.0)
				_tgt_hand_r = Vector3(lerpf(0.10, -0.45, sw_u), 0.0, 0.0)
				_tgt_ua_l = Vector3(0.0, -0.22, -0.82)
				_tgt_fa_l = Vector3(0.0, -1.15, 0.0)
				_tgt_th_l = Vector3(-0.52, 0.0, 0.10)
				_tgt_sn_l = Vector3(0.76, 0.0, 0.0)
				_tgt_th_r = Vector3(0.46, 0.0, -0.10)
				_tgt_sn_r = Vector3(0.36, 0.0, 0.0)
				_tw_hips = 0.92
				_tw_spine = 0.98
				_tw_head = 0.92
				_tw_arm_r = 1.0
				_tw_arm_l = 0.90
				_tw_leg_l = 0.82
				_tw_leg_r = 0.82
			else:
				out_body_pos = Vector3(0.0, -0.01 * (1.0 - p), lerpf(0.26, 0.0, p))
				out_body_rot.y = lerpf(0.32, 0.0, p)
				_tgt_spine = Vector3(lerpf(0.20, 0.05, p), lerpf(0.46, 0.0, p), 0.0)
				_tgt_ua_r = Vector3(0.0, lerpf(1.62, 0.52, p), lerpf(0.48, 0.72, p))
				_tgt_fa_r = Vector3(0.0, lerpf(0.20, 1.25, p), 0.0)
				_tw_spine = 0.78 * (1.0 - p * 0.65)
				_tw_arm_r = 0.86 * (1.0 - p * 0.65)

		"sword_slash_left":
			# Crisp Lost Saga reverse left-to-right sword slash (lower-left -> upper-right backhand!)
			if ph == "windup":
				out_body_pos = Vector3(0.0, -0.05, -0.06)
				out_body_rot = Vector3(0.12, 0.44, 0.0)
				out_body_scale = Vector3(1.06, 0.95, 1.05)
				_tgt_hips = Vector3(0.10, 0.34, 0.0)
				_tgt_spine = Vector3(0.18, 0.54, 0.0)
				_tgt_head = Vector3(-0.12, -0.68, 0.0)
				_tgt_ua_r = Vector3(0.0, 1.72, 0.58)
				_tgt_fa_r = Vector3(0.0, 0.78, 0.0)
				_tgt_hand_r = Vector3(0.20, 0.0, 0.0)
				_tgt_ua_l = Vector3(0.0, -0.35, -0.78)
				_tgt_fa_l = Vector3(0.0, -1.25, 0.0)
				_tgt_th_l = Vector3(-0.36, 0.0, 0.12)
				_tgt_sn_l = Vector3(0.64, 0.0, 0.0)
				_tgt_th_r = Vector3(0.24, 0.0, -0.12)
				_tgt_sn_r = Vector3(0.44, 0.0, 0.0)
				_tw_hips = 0.86
				_tw_spine = 0.94
				_tw_head = 0.90
				_tw_arm_r = 0.98
				_tw_arm_l = 0.88
				_tw_leg_l = 0.78
				_tw_leg_r = 0.78
			elif ph == "active":
				out_blend_speed = 66.0
				var sw_u: float = clampf(0.68 + ease_out * 0.32, 0.0, 1.0)
				out_body_pos = Vector3(0.0, -0.02, 0.36)
				out_body_rot = Vector3(0.12, -0.44, 0.0)
				out_body_scale = Vector3(0.94, 1.02, 1.15)
				_tgt_hips = Vector3(0.06, -0.36, 0.0)
				_tgt_spine = Vector3(0.16, -0.60, 0.0)
				_tgt_head = Vector3(-0.12, 0.78, 0.0)
				_tgt_ua_r = Vector3(0.0, lerpf(1.68, -0.22, sw_u), lerpf(0.45, -0.72, sw_u))
				_tgt_fa_r = Vector3(0.0, 0.10, 0.0)
				_tgt_hand_r = Vector3(lerpf(0.12, -0.38, sw_u), 0.0, 0.0)
				_tgt_ua_l = Vector3(0.0, -0.88, -0.45)
				_tgt_fa_l = Vector3(0.0, -1.35, 0.0)
				_tgt_th_l = Vector3(-0.50, 0.0, 0.10)
				_tgt_sn_l = Vector3(0.72, 0.0, 0.0)
				_tgt_th_r = Vector3(0.44, 0.0, -0.10)
				_tgt_sn_r = Vector3(0.36, 0.0, 0.0)
				_tw_hips = 0.92
				_tw_spine = 0.98
				_tw_head = 0.92
				_tw_arm_r = 1.0
				_tw_arm_l = 0.90
				_tw_leg_l = 0.82
				_tw_leg_r = 0.82
			else:
				out_body_pos = Vector3(0.0, -0.01 * (1.0 - p), lerpf(0.26, 0.0, p))
				out_body_rot.y = lerpf(-0.32, 0.0, p)
				_tgt_spine = Vector3(lerpf(0.14, 0.05, p), lerpf(-0.42, 0.0, p), 0.0)
				_tgt_ua_r = Vector3(0.0, lerpf(-0.10, 0.52, p), lerpf(-0.56, 0.72, p))
				_tgt_fa_r = Vector3(0.0, lerpf(0.16, 1.25, p), 0.0)
				_tw_spine = 0.78 * (1.0 - p * 0.65)
				_tw_arm_r = 0.86 * (1.0 - p * 0.65)

		"overhead_slam":
			if ph == "windup":
				# Braced upright overhead hoist (NO backward limbo lean!)
				out_body_pos = Vector3(0.0, 0.10 * clampf(p * 1.35, 0.25, 1.0), -0.06)
				out_body_rot = Vector3(-0.08, 0.0, 0.0)
				out_body_scale = Vector3(1.02, 1.04, 1.02)
				_tgt_hips = Vector3(-0.06, 0.0, 0.0)
				_tgt_spine = Vector3(-0.16, 0.0, 0.0)
				_tgt_head = Vector3(0.14, 0.0, 0.0)
				_tgt_sh_r = Vector3(0.0, 0.0, -0.34)
				_tgt_ua_r = Vector3(0.0, 0.30, -1.56)
				_tgt_fa_r = Vector3(0.0, 0.42, -0.18)
				_tgt_sh_l = Vector3(0.0, 0.0, 0.34)
				_tgt_ua_l = Vector3(0.0, -0.30, 1.56)
				_tgt_fa_l = Vector3(0.0, -0.42, 0.18)
				_tgt_th_l = Vector3(-0.46, 0.0, 0.14)
				_tgt_sn_l = Vector3(0.88, 0.0, 0.0)
				_tgt_th_r = Vector3(-0.46, 0.0, -0.14)
				_tgt_sn_r = Vector3(0.88, 0.0, 0.0)
				_tw_hips = 0.88
				_tw_spine = 0.96
				_tw_head = 0.88
				_tw_arm_r = 0.98
				_tw_arm_l = 0.98
				_tw_leg_l = 0.86
				_tw_leg_r = 0.86
			elif ph == "active":
				# Frame-1 crushing floor impact snap!
				out_blend_speed = 66.0
				var slam_t: float = clampf(0.74 + p * 1.26, 0.0, 1.0)
				var drop_y: float = lerpf(0.08, -0.01, slam_t)
				var slam_squash: float = clampf(0.66 + p * 1.34, 0.0, 1.0)
				out_body_pos = Vector3(0.0, drop_y, 0.34)
				out_body_rot = Vector3(0.24, 0.0, 0.0)
				out_body_scale = Vector3(
					lerpf(0.98, 1.16, slam_squash),
					lerpf(1.04, 0.86, slam_squash),
					lerpf(0.98, 1.16, slam_squash)
				)
				_tgt_hips = Vector3(0.18, 0.0, 0.0)
				_tgt_spine = Vector3(0.52, 0.0, 0.0)
				_tgt_head = Vector3(-0.30, 0.0, 0.0)
				var arm_pitch_r: float = lerpf(0.95, 1.28, slam_t)
				var arm_drop_r: float = lerpf(-0.12, 0.44, slam_t)
				_tgt_ua_r = Vector3(0.0, arm_pitch_r, arm_drop_r)
				_tgt_fa_r = Vector3(0.0, 0.18, 0.0)
				_tgt_ua_l = Vector3(0.0, -arm_pitch_r, -arm_drop_r)
				_tgt_fa_l = Vector3(0.0, -0.18, 0.0)
				_tgt_th_l = Vector3(-0.60, 0.0, 0.14)
				_tgt_sn_l = Vector3(1.00, 0.0, 0.0)
				_tgt_th_r = Vector3(0.42, 0.0, -0.14)
				_tgt_sn_r = Vector3(0.46, 0.0, 0.0)
				_tw_hips = 0.90
				_tw_spine = 0.98
				_tw_head = 0.88
				_tw_arm_r = 0.98
				_tw_arm_l = 0.98
				_tw_leg_l = 0.86
				_tw_leg_r = 0.86
			else:
				out_body_pos = Vector3(0.0, 0.0, lerpf(0.22, 0.0, p))
				out_body_rot.x = lerpf(0.18, 0.0, p)
				out_body_scale = Vector3.ONE.lerp(Vector3(1.08, 0.94, 1.08), 1.0 - p)
				_tgt_spine = Vector3(lerpf(0.36, 0.05, p), 0.0, 0.0)
				_tgt_ua_r = Vector3(0.0, lerpf(1.15, 0.45, p), lerpf(0.32, 0.85, p))
				_tgt_ua_l = Vector3(0.0, lerpf(-1.15, -0.45, p), lerpf(-0.32, -0.85, p))
				_tw_spine = 0.80 * (1.0 - p * 0.65)
				_tw_arm_r = 0.82 * (1.0 - p * 0.65)
				_tw_arm_l = 0.82 * (1.0 - p * 0.65)

		"rapid_flurry":
			if ph == "windup":
				out_body_pos = Vector3(0.0, -0.02, -0.06)
				out_body_rot.x = 0.12
				_tgt_spine = Vector3(0.20, 0.0, 0.0)
				_tgt_ua_l = Vector3(0.0, -0.85, -0.68)
				_tgt_fa_l = Vector3(0.0, -1.88, 0.0)
				_tgt_ua_r = Vector3(0.0, 0.85, 0.68)
				_tgt_fa_r = Vector3(0.0, 1.88, 0.0)
				_tgt_th_l = Vector3(-0.28, 0.0, 0.12)
				_tgt_sn_l = Vector3(0.54, 0.0, 0.0)
				_tgt_th_r = Vector3(0.18, 0.0, -0.12)
				_tgt_sn_r = Vector3(0.36, 0.0, 0.0)
				_tw_spine = 0.85
				_tw_arm_l = 0.90
				_tw_arm_r = 0.90
				_tw_leg_l = 0.72
				_tw_leg_r = 0.72
			elif ph == "active":
				out_blend_speed = 48.0
				var fl: float = sin(t * 54.0)
				var l_ext: float = maxf(0.0, fl)
				var r_ext: float = maxf(0.0, -fl)
				out_body_pos = Vector3(fl * 0.035, -0.01, 0.25)
				out_body_rot.x = 0.18
				out_body_scale = Vector3(0.96, 1.00, 1.12)
				_tgt_spine = Vector3(0.22, -fl * 0.56, 0.0)
				_tgt_head = Vector3(-0.16, fl * 0.45, 0.0)
				_tgt_ua_l = Vector3(0.0, lerpf(-0.55, -1.05, l_ext), lerpf(-0.72, -0.06, l_ext))
				_tgt_fa_l = Vector3(0.0, lerpf(-1.82, -0.06, l_ext), 0.0)
				_tgt_ua_r = Vector3(0.0, lerpf(0.55, 1.05, r_ext), lerpf(0.72, 0.06, r_ext))
				_tgt_fa_r = Vector3(0.0, lerpf(1.82, 0.06, r_ext), 0.0)
				_tgt_th_l = Vector3(-0.44, 0.0, 0.10)
				_tgt_sn_l = Vector3(0.68, 0.0, 0.0)
				_tgt_th_r = Vector3(0.36, 0.0, -0.10)
				_tgt_sn_r = Vector3(0.38, 0.0, 0.0)
				_tw_spine = 0.94
				_tw_head = 0.88
				_tw_arm_l = 0.98
				_tw_arm_r = 0.98
				_tw_leg_l = 0.72
				_tw_leg_r = 0.72
			else:
				out_body_pos = Vector3(0.0, -0.01 * (1.0 - p), lerpf(0.18, 0.0, p))
				_tw_spine = 0.50 * (1.0 - p)
				_tw_arm_l = 0.55 * (1.0 - p)
				_tw_arm_r = 0.55 * (1.0 - p)

		"kunai_throw":
			if ph == "windup":
				# Right shoulder cocked back (-Y) ready to whip forward!
				out_body_pos = Vector3(0.0, -0.02, -0.06)
				out_body_rot = Vector3(0.06, -0.32, 0.0)
				_tgt_spine = Vector3(-0.08, -0.32, 0.0)
				_tgt_head = Vector3(0.06, 0.54, 0.0)
				_tgt_ua_r = Vector3(0.0, -0.25, -0.92)
				_tgt_fa_r = Vector3(0.0, 1.48, 0.0)
				_tgt_ua_l = Vector3(0.0, -1.05, -0.10)
				_tgt_fa_l = Vector3(0.0, -0.25, 0.0)
				_tgt_th_l = Vector3(-0.24, 0.0, 0.12)
				_tgt_sn_l = Vector3(0.44, 0.0, 0.0)
				_tw_spine = 0.88
				_tw_head = 0.86
				_tw_arm_r = 0.94
				_tw_arm_l = 0.88
				_tw_leg_l = 0.65
			elif ph == "active":
				# Right shoulder snaps forward (+Y) throwing straight ahead at +Z!
				out_body_pos = Vector3(0.0, -0.01, 0.18)
				out_body_rot = Vector3(0.14, 0.30, 0.0)
				_tgt_spine = Vector3(0.20, 0.50, 0.0)
				_tgt_head = Vector3(-0.14, -0.66, 0.0)
				_tgt_ua_r = Vector3(0.0, 0.77, 0.28)
				_tgt_fa_r = Vector3(0.0, 0.10, 0.0)
				_tgt_ua_l = Vector3(0.0, -0.25, -0.82)
				_tgt_fa_l = Vector3(0.0, -1.25, 0.0)
				_tgt_th_l = Vector3(-0.34, 0.0, 0.12)
				_tgt_sn_l = Vector3(0.56, 0.0, 0.0)
				_tw_spine = 0.92
				_tw_head = 0.88
				_tw_arm_r = 0.96
				_tw_arm_l = 0.88
				_tw_leg_l = 0.70
			else:
				out_body_pos = Vector3(0.0, 0.0, lerpf(0.12, 0.0, p))
				out_body_rot.y = lerpf(0.20, 0.0, p)
				_tw_spine = 0.55 * (1.0 - p)
				_tw_arm_r = 0.65 * (1.0 - p)

		"rasengan_charge":
			if ph == "windup":
				# Low braced stance cupping energy sphere near right hip/chest (-Y coil)
				out_body_pos = Vector3(0.0, -0.08, -0.08)
				out_body_rot.x = 0.14
				out_body_scale = Vector3(1.06, 0.93, 1.06)
				_tgt_hips = Vector3(0.12, -0.32, 0.0)
				_tgt_spine = Vector3(0.20, -0.52, 0.0)
				_tgt_head = Vector3(-0.18, 0.58, 0.0)
				_tgt_ua_r = Vector3(0.0, 0.45, 0.82)
				_tgt_fa_r = Vector3(0.0, 1.38, 0.0)
				_tgt_ua_l = Vector3(0.0, -0.95, -0.45)
				_tgt_fa_l = Vector3(0.0, -1.18, 0.0)
				_tgt_th_l = Vector3(-0.55, 0.0, 0.12)
				_tgt_sn_l = Vector3(1.06, 0.0, 0.0)
				_tgt_th_r = Vector3(-0.45, 0.0, -0.12)
				_tgt_sn_r = Vector3(0.94, 0.0, 0.0)
				_tw_hips = 0.84
				_tw_spine = 0.92
				_tw_head = 0.88
				_tw_arm_r = 0.95
				_tw_arm_l = 0.92
				_tw_leg_l = 0.82
				_tw_leg_r = 0.82
			elif ph == "active":
				# Explosive forward lunge slamming palm/sphere straight ahead (+Y drive -> +Z palm!)
				out_body_pos = Vector3(0.0, -0.02, 0.40)
				out_body_rot.x = 0.20
				out_body_scale = Vector3(0.95, 1.02, 1.14)
				_tgt_hips = Vector3(0.08, 0.34, 0.0)
				_tgt_spine = Vector3(0.24, 0.62, 0.0)
				_tgt_head = Vector3(-0.18, -0.72, 0.0)
				_tgt_sh_r = Vector3(0.0, 0.22, 0.0)
				_tgt_ua_r = Vector3(0.0, 0.39, 0.04)
				_tgt_fa_r = Vector3(0.0, 0.06, 0.0)
				_tgt_ua_l = Vector3(0.0, -0.45, -0.82)
				_tgt_fa_l = Vector3(0.0, -0.75, 0.0)
				_tgt_th_l = Vector3(-0.58, 0.0, 0.10)
				_tgt_sn_l = Vector3(0.84, 0.0, 0.0)
				_tgt_th_r = Vector3(0.48, 0.0, -0.10)
				_tgt_sn_r = Vector3(0.36, 0.0, 0.0)
				_tw_hips = 0.88
				_tw_spine = 0.96
				_tw_head = 0.90
				_tw_arm_r = 0.98
				_tw_arm_l = 0.88
				_tw_leg_l = 0.84
				_tw_leg_r = 0.84
			else:
				out_body_pos = Vector3(0.0, -0.01 * (1.0 - p), lerpf(0.28, 0.0, p))
				_tw_spine = 0.70 * (1.0 - p * 0.7)
				_tw_arm_r = 0.78 * (1.0 - p * 0.7)

		"beam_cast":
			var is_breath: bool = (attack_id == "a_s_kaido_bolo" or attack_id == "z_bijuu_beam" or attack_id == "a_s_itachi_fireball")
			if ph == "windup":
				out_body_pos = Vector3(0.0, -0.04, -0.08)
				out_body_rot.x = -0.12
				out_body_scale = Vector3(1.05, 0.95, 1.05)
				_tgt_th_l = Vector3(-0.28, 0.0, 0.14)
				_tgt_sn_l = Vector3(0.56, 0.0, 0.0)
				_tgt_th_r = Vector3(-0.24, 0.0, -0.14)
				_tgt_sn_r = Vector3(0.50, 0.0, 0.0)
				if is_breath:
					# Deep lung intake leaning head back & flaring arms wide
					_tgt_spine = Vector3(-0.28, 0.0, 0.0)
					_tgt_head = Vector3(-0.38, 0.0, 0.0)
					_tgt_ua_r = Vector3(0.0, -0.45, 0.35)
					_tgt_fa_r = Vector3(0.0, 0.65, 0.0)
					_tgt_ua_l = Vector3(0.0, 0.45, -0.35)
					_tgt_fa_l = Vector3(0.0, -0.65, 0.0)
				else:
					# Two-hand energy gather at right hip (-Y gather)
					_tgt_spine = Vector3(0.12, -0.40, 0.0)
					_tgt_head = Vector3(-0.08, 0.36, 0.0)
					_tgt_ua_r = Vector3(0.0, 0.55, 0.72)
					_tgt_fa_r = Vector3(0.0, 1.55, 0.0)
					_tgt_ua_l = Vector3(0.0, -1.05, -0.45)
					_tgt_fa_l = Vector3(0.0, -1.45, 0.0)
				_tw_spine = 0.90
				_tw_head = 0.90
				_tw_arm_r = 0.92
				_tw_arm_l = 0.92
				_tw_leg_l = 0.72
				_tw_leg_r = 0.72
			elif ph == "active":
				out_body_pos = Vector3(0.0, -0.02, 0.18)
				out_body_rot.x = 0.14
				out_body_scale = Vector3(1.06, 0.98, 1.08)
				if is_breath:
					_tgt_spine = Vector3(0.28, 0.0, 0.0)
					_tgt_head = Vector3(0.16, 0.0, 0.0)
					_tgt_ua_r = Vector3(0.0, -0.68, 0.52)
					_tgt_fa_r = Vector3(0.0, 0.45, 0.0)
					_tgt_ua_l = Vector3(0.0, 0.68, -0.52)
					_tgt_fa_l = Vector3(0.0, -0.45, 0.0)
				else:
					_tgt_spine = Vector3(0.20, 0.0, 0.0)
					_tgt_head = Vector3(-0.14, 0.0, 0.0)
					_tgt_ua_r = Vector3(0.0, 1.48, 0.06)
					_tgt_fa_r = Vector3(0.0, 0.14, 0.0)
					_tgt_ua_l = Vector3(0.0, -1.48, -0.06)
					_tgt_fa_l = Vector3(0.0, -0.14, 0.0)
				_tgt_th_l = Vector3(-0.46, 0.0, 0.16)
				_tgt_sn_l = Vector3(0.72, 0.0, 0.0)
				_tgt_th_r = Vector3(0.42, 0.0, -0.16)
				_tgt_sn_r = Vector3(0.42, 0.0, 0.0)
				_tw_spine = 0.94
				_tw_head = 0.92
				_tw_arm_r = 0.96
				_tw_arm_l = 0.96
				_tw_leg_l = 0.80
				_tw_leg_r = 0.80
			else:
				out_body_pos = Vector3(0.0, -0.01 * (1.0 - p), lerpf(0.12, 0.0, p))
				_tw_spine = 0.65 * (1.0 - p)
				_tw_arm_r = 0.72 * (1.0 - p)
				_tw_arm_l = 0.72 * (1.0 - p)

		"air_dive_kick":
			if ph == "windup":
				# Mid-air tight coil tuck before shooting diagonally downward
				out_body_pos = Vector3(0.0, 0.24, -0.04)
				out_body_rot = Vector3(-0.34, 0.22, 0.0)
				out_body_scale = Vector3(1.06, 0.90, 1.06)
				_tgt_hips = Vector3(-0.22, 0.0, 0.0)
				_tgt_spine = Vector3(0.38, 0.0, 0.0)
				_tgt_th_r = Vector3(-1.25, 0.0, -0.14)
				_tgt_sn_r = Vector3(1.85, 0.0, 0.0)
				_tgt_th_l = Vector3(-1.10, 0.0, 0.14)
				_tgt_sn_l = Vector3(1.75, 0.0, 0.0)
				_tgt_ua_r = Vector3(0.0, 0.65, 0.72)
				_tgt_ua_l = Vector3(0.0, -0.65, -0.72)
				_tw_hips = 0.84
				_tw_spine = 0.88
				_tw_leg_r = 0.94
				_tw_leg_l = 0.92
				_tw_arm_r = 0.85
				_tw_arm_l = 0.85
			elif ph == "active":
				# Dynamic Rider-Kick diagonal dive with right leg rammed forward-down!
				out_body_pos = Vector3(0.0, 0.04, 0.24)
				out_body_rot = Vector3(0.62, 0.24, -0.14)
				out_body_scale = Vector3(0.94, 0.98, 1.15)
				_tgt_hips = Vector3(-0.18, 0.18, 0.0)
				_tgt_spine = Vector3(-0.26, 0.24, 0.0)
				_tgt_head = Vector3(-0.28, -0.22, 0.0)
				_tgt_th_r = Vector3(-1.38, 0.08, -0.14)
				_tgt_sn_r = Vector3(0.08, 0.0, 0.0)
				_tgt_ft_r = Vector3(0.45, 0.0, 0.0)
				_tgt_th_l = Vector3(-0.48, 0.0, 0.18)
				_tgt_sn_l = Vector3(1.65, 0.0, 0.0)
				_tgt_ua_r = Vector3(0.0, -0.72, 0.48)
				_tgt_fa_r = Vector3(0.0, 0.45, 0.0)
				_tgt_ua_l = Vector3(0.0, 0.72, -0.48)
				_tgt_fa_l = Vector3(0.0, -0.45, 0.0)
				_tw_hips = 0.90
				_tw_spine = 0.92
				_tw_head = 0.88
				_tw_leg_r = 0.98
				_tw_leg_l = 0.94
				_tw_arm_r = 0.90
				_tw_arm_l = 0.90
			else:
				out_body_pos = Vector3(0.0, lerpf(0.02, 0.0, p), lerpf(0.14, 0.0, p))
				out_body_rot.x = lerpf(0.28, 0.0, p)
				_tw_leg_r = 0.65 * (1.0 - p)
				_tw_spine = 0.65 * (1.0 - p)

		"dash_shoulder_ram":
			if ph == "windup":
				out_body_pos = Vector3(0.0, -0.06, -0.08)
				out_body_rot = Vector3(0.14, -0.58, 0.0)
				out_body_scale = Vector3(1.06, 0.94, 1.06)
				_tgt_spine = Vector3(0.20, -0.38, 0.0)
				_tgt_ua_r = Vector3(0.0, 0.95, 0.78)
				_tgt_fa_r = Vector3(0.0, 1.68, 0.0)
				_tgt_th_l = Vector3(-0.42, 0.0, 0.12)
				_tgt_sn_l = Vector3(0.78, 0.0, 0.0)
				_tgt_th_r = Vector3(-0.34, 0.0, -0.12)
				_tgt_sn_r = Vector3(0.68, 0.0, 0.0)
				_tw_spine = 0.88
				_tw_arm_r = 0.90
				_tw_leg_l = 0.76
				_tw_leg_r = 0.76
			elif ph == "active":
				out_body_pos = Vector3(0.0, -0.02, 0.42)
				out_body_rot = Vector3(0.24, 0.92, -0.14)
				out_body_scale = Vector3(1.08, 0.95, 1.15)
				_tgt_spine = Vector3(0.24, 0.42, -0.18)
				_tgt_head = Vector3(-0.22, -0.92, 0.0)
				_tgt_ua_r = Vector3(0.0, 1.05, 0.82)
				_tgt_fa_r = Vector3(0.0, 1.72, 0.0)
				_tgt_ua_l = Vector3(0.0, 0.75, -0.55)
				_tgt_fa_l = Vector3(0.0, -0.45, 0.0)
				_tgt_th_l = Vector3(-0.70, 0.0, 0.12)
				_tgt_sn_l = Vector3(0.95, 0.0, 0.0)
				_tgt_th_r = Vector3(0.54, 0.0, -0.12)
				_tgt_sn_r = Vector3(0.42, 0.0, 0.0)
				_tw_spine = 0.92
				_tw_head = 0.92
				_tw_arm_r = 0.95
				_tw_arm_l = 0.88
				_tw_leg_l = 0.82
				_tw_leg_r = 0.82
			else:
				out_body_pos = Vector3(0.0, -0.01 * (1.0 - p), lerpf(0.28, 0.0, p))
				out_body_rot = Vector3(0.16 * (1.0 - p), lerpf(0.65, 0.0, p), 0.0)
				_tw_spine = 0.68 * (1.0 - p)
				_tw_arm_r = 0.70 * (1.0 - p)

		"grab_throw":
			if ph == "windup":
				# Two-hand forward clinch reach
				out_body_pos = Vector3(0.0, -0.03, 0.16)
				out_body_rot.x = 0.14
				_tgt_spine = Vector3(0.24, 0.0, 0.0)
				_tgt_ua_r = Vector3(0.0, 1.25, 0.15)
				_tgt_fa_r = Vector3(0.0, 0.55, 0.0)
				_tgt_ua_l = Vector3(0.0, -1.25, -0.15)
				_tgt_fa_l = Vector3(0.0, -0.55, 0.0)
				_tgt_th_l = Vector3(-0.34, 0.0, 0.12)
				_tgt_sn_l = Vector3(0.60, 0.0, 0.0)
				_tw_spine = 0.88
				_tw_arm_r = 0.94
				_tw_arm_l = 0.94
				_tw_leg_l = 0.72
			elif ph == "active":
				# Heavy over-shoulder / forward slam heave with compensated left/right arm yaw!
				out_body_pos = Vector3(0.0, -0.02, 0.22)
				out_body_rot = Vector3(0.20, 0.48, 0.0)
				out_body_scale = Vector3(1.06, 0.96, 1.10)
				_tgt_spine = Vector3(0.32, 0.44, 0.0)
				_tgt_head = Vector3(-0.20, -0.78, 0.0)
				var heave_z: float = lerpf(-0.92, 0.60, ease_out)
				_tgt_ua_r = Vector3(0.0, 0.62, heave_z)
				_tgt_fa_r = Vector3(0.0, 0.28, 0.0)
				_tgt_ua_l = Vector3(0.0, -1.85, -heave_z)
				_tgt_fa_l = Vector3(0.0, -0.28, 0.0)
				_tgt_th_l = Vector3(-0.38, 0.0, 0.12)
				_tgt_sn_l = Vector3(0.68, 0.0, 0.0)
				_tw_spine = 0.94
				_tw_head = 0.86
				_tw_arm_r = 0.96
				_tw_arm_l = 0.96
				_tw_leg_l = 0.74
			else:
				out_body_pos = Vector3(0.0, -0.01 * (1.0 - p), lerpf(0.14, 0.0, p))
				out_body_rot.y = lerpf(0.35, 0.0, p)
				_tw_spine = 0.65 * (1.0 - p)
				_tw_arm_r = 0.65 * (1.0 - p)
				_tw_arm_l = 0.65 * (1.0 - p)

		"guard_counter":
			if ph == "windup":
				out_body_pos = Vector3(0.0, -0.04, -0.04)
				_tgt_spine = Vector3(0.16, 0.0, 0.0)
				_tgt_ua_r = Vector3(0.0, 1.12, 0.48)
				_tgt_fa_r = Vector3(0.0, 1.68, -0.35)
				_tgt_ua_l = Vector3(0.0, -1.12, -0.48)
				_tgt_fa_l = Vector3(0.0, -1.68, 0.35)
				_tw_spine = 0.78
				_tw_arm_r = 0.92
				_tw_arm_l = 0.92
			elif ph == "active":
				out_body_pos = Vector3(0.0, 0.0, 0.22)
				out_body_rot.x = 0.14
				_tgt_spine = Vector3(0.20, 0.38, 0.0)
				_tgt_ua_r = Vector3(0.0, 1.25, 0.08)
				_tgt_fa_r = Vector3(0.0, 0.16, 0.0)
				_tgt_ua_l = Vector3(0.0, -0.88, -0.62)
				_tgt_fa_l = Vector3(0.0, -1.35, 0.0)
				_tw_spine = 0.90
				_tw_arm_r = 0.96
				_tw_arm_l = 0.88
			else:
				out_body_pos = Vector3(0.0, 0.0, lerpf(0.16, 0.0, p))
				_tw_spine = 0.55 * (1.0 - p)
				_tw_arm_r = 0.65 * (1.0 - p)

func _step_bone_state(b: float) -> void:
	_cur_hips_y_offset = lerpf(_cur_hips_y_offset, _tgt_hips_y_offset, b)
	_w_hips = lerpf(_w_hips, _tw_hips, b)
	_w_spine = lerpf(_w_spine, _tw_spine, b)
	_w_head = lerpf(_w_head, _tw_head, b)
	_w_arm_l = lerpf(_w_arm_l, _tw_arm_l, b)
	_w_arm_r = lerpf(_w_arm_r, _tw_arm_r, b)
	_w_leg_l = lerpf(_w_leg_l, _tw_leg_l, b)
	_w_leg_r = lerpf(_w_leg_r, _tw_leg_r, b)

	_cur_hips = _cur_hips.lerp(_tgt_hips, b)
	_cur_spine = _cur_spine.lerp(_tgt_spine, b)
	_cur_head = _cur_head.lerp(_tgt_head, b)
	_cur_sh_l = _cur_sh_l.lerp(_tgt_sh_l, b)
	_cur_ua_l = _cur_ua_l.lerp(_tgt_ua_l, b)
	_cur_fa_l = _cur_fa_l.lerp(_tgt_fa_l, b)
	_cur_hand_l = _cur_hand_l.lerp(_tgt_hand_l, b)
	_cur_sh_r = _cur_sh_r.lerp(_tgt_sh_r, b)
	_cur_ua_r = _cur_ua_r.lerp(_tgt_ua_r, b)
	_cur_fa_r = _cur_fa_r.lerp(_tgt_fa_r, b)
	_cur_hand_r = _cur_hand_r.lerp(_tgt_hand_r, b)
	_cur_th_l = _cur_th_l.lerp(_tgt_th_l, b)
	_cur_sn_l = _cur_sn_l.lerp(_tgt_sn_l, b)
	_cur_ft_l = _cur_ft_l.lerp(_tgt_ft_l, b)
	_cur_th_r = _cur_th_r.lerp(_tgt_th_r, b)
	_cur_sn_r = _cur_sn_r.lerp(_tgt_sn_r, b)
	_cur_ft_r = _cur_ft_r.lerp(_tgt_ft_r, b)

func _apply_bones_to_skeleton() -> void:
	if _skeleton == null:
		return

	# DEF-spine.001 has no rotation track in base_fighter.glb clips; always anchor from its rest pose.
	var sp1_idx: int = _bone_idx[BoneSlot.SPINE1]
	if sp1_idx >= 0:
		_skeleton.set_bone_pose_rotation(sp1_idx, _local_rest_rot[BoneSlot.SPINE1])

	if _w_hips > 0.002:
		_apply_rest_target(BoneSlot.HIPS, _cur_hips, _w_hips)

	var hips_idx: int = _bone_idx[BoneSlot.HIPS]
	if hips_idx >= 0:
		if absf(_cur_hips_y_offset) > 0.002:
			var hips_delta: Vector3 = _parent_rest_g_inv[BoneSlot.HIPS] * Vector3(0.0, _cur_hips_y_offset, 0.0)
			_skeleton.set_bone_pose_position(hips_idx, _local_rest_pos[BoneSlot.HIPS] + hips_delta)
			_hips_pos_dirty = true
		elif _hips_pos_dirty:
			_skeleton.set_bone_pose_position(hips_idx, _local_rest_pos[BoneSlot.HIPS])
			_hips_pos_dirty = false

	if _w_spine > 0.002:
		_apply_rest_target(BoneSlot.SPINE1, _cur_spine * 0.26, _w_spine)
		_apply_rest_target(BoneSlot.SPINE2, _cur_spine * 0.36, _w_spine)
		_apply_rest_target(BoneSlot.SPINE3, _cur_spine * 0.38, _w_spine)

	if _w_head > 0.002:
		_apply_rest_target(BoneSlot.NECK, _cur_head * 0.35, _w_head)
		_apply_rest_target(BoneSlot.HEAD, _cur_head * 0.65, _w_head)

	var limb_m: float = clampf(limb_weight_mult, 0.25, 1.0)
	if _w_arm_l * limb_m > 0.002:
		var al_w: float = _w_arm_l * limb_m
		if not _cur_sh_l.is_zero_approx():
			_apply_rest_target(BoneSlot.SHOULDER_L, _cur_sh_l, al_w * 0.85)
		_apply_rest_target(BoneSlot.UARM_L, _cur_ua_l, al_w)
		_apply_rest_target(BoneSlot.FARM_L, _cur_fa_l, al_w)
		if not _cur_hand_l.is_zero_approx():
			_apply_rest_target(BoneSlot.HAND_L, _cur_hand_l, al_w * 0.85)

	if _w_arm_r * limb_m > 0.002:
		var ar_w: float = _w_arm_r * limb_m
		if not _cur_sh_r.is_zero_approx():
			_apply_rest_target(BoneSlot.SHOULDER_R, _cur_sh_r, ar_w * 0.85)
		_apply_rest_target(BoneSlot.UARM_R, _cur_ua_r, ar_w)
		_apply_rest_target(BoneSlot.FARM_R, _cur_fa_r, ar_w)
		if not _cur_hand_r.is_zero_approx():
			_apply_rest_target(BoneSlot.HAND_R, _cur_hand_r, ar_w * 0.85)

	if _w_leg_l * limb_m > 0.002:
		var ll_w: float = _w_leg_l * limb_m
		_apply_rest_target(BoneSlot.THIGH_L, _cur_th_l, ll_w)
		_apply_rest_target(BoneSlot.SHIN_L, _cur_sn_l, ll_w)
		if not _cur_ft_l.is_zero_approx():
			_apply_rest_target(BoneSlot.FOOT_L, _cur_ft_l, ll_w * 0.85)

	if _w_leg_r * limb_m > 0.002:
		var lr_w: float = _w_leg_r * limb_m
		_apply_rest_target(BoneSlot.THIGH_R, _cur_th_r, lr_w)
		_apply_rest_target(BoneSlot.SHIN_R, _cur_sn_r, lr_w)
		if not _cur_ft_r.is_zero_approx():
			_apply_rest_target(BoneSlot.FOOT_R, _cur_ft_r, lr_w * 0.85)

func _apply_rest_target(slot: int, euler_model: Vector3, weight: float) -> void:
	var bi: int = _bone_idx[slot]
	if bi < 0:
		return
	var q_model: Quaternion = Quaternion.from_euler(euler_model)
	var p_inv: Quaternion = _parent_rest_g_inv[slot]
	var p_g: Quaternion = _parent_rest_g[slot]
	var l_rest: Quaternion = _local_rest_rot[slot]
	var q_target: Quaternion = (p_inv * q_model * p_g) * l_rest
	if weight >= 0.998:
		_skeleton.set_bone_pose_rotation(bi, q_target)
	else:
		var q_cur: Quaternion = _skeleton.get_bone_pose_rotation(bi)
		_skeleton.set_bone_pose_rotation(bi, q_cur.slerp(q_target, weight))
