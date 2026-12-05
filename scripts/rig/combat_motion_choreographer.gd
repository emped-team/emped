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
	"mixamo_heavy_slam",
	"mixamo_mutant_punch",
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
	"agile_sand_kick",
	"bal_duck_hook",
	"heavy_hand_clap",
	"heavy_ground_pound",
	"heavy_air_slam",
	"heavy_two_hand_overhead",
	"heavy_two_hand_swing",
	"heavy_breach_charge",
	"heavy_quake_burst",
	"heavy_backfist_air",
	"heavy_hook_dash",
	"heavy_upper_rush",
	"agile_double_kick",
	"agile_air_front_kick",
	"agile_rising_kick_launch",
	"agile_rising_snap_kick",
	"agile_dash_upper_launch",
	"agile_air_kick_1",
	"agile_air_kick_2",
	"agile_air_kick_3",
	"agile_air_axe_drop",
	"agile_air_uppercut",
	"bal_spin_kick",
	"bal_push_kick",
	"bal_roundhouse_ext",
	"bal_air_side_kick",
	"bal_heel_drop_bounce",
	"bal_dive_axe_slam",
	"bal_overhead_smash",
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
	"otg_lift",
	"knockback",
	"downed",
	"hard_knockdown",
	"wall_splat",
	"ground_bounce",
	"screw_spin",
	"screw_slide",
	"escape_backflip",
	"escape_tech_stand",
]

const SWORD_ARCHETYPES: PackedStringArray = ["sword", "dual_sword", "heavy"]
const _CLIPS_HIT_LIGHT: PackedStringArray = ["mixamo/Head_Hit", "Hit_Head", "Hit_Chest", "kk/Hit_A"]
const _CLIPS_HIT_HEAVY: PackedStringArray = ["mixamo/Standing_React_Large_From_Front", "Hit_Chest", "Hit_Head", "kk/Hit_A"]
const _CLIPS_HIT_KNEEL: PackedStringArray = ["mixamo/Stomach_Hit", "mixamo/Kidney_Hit", "Hit_Chest"]
const _CLIPS_HIT_DOWNED: PackedStringArray = ["mixamo/Falling_Back_Death", "Death01", "Hit_Head"]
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
const _CLIPS_MIXAMO_SPINNING_BACK_KICK: PackedStringArray = ["ext/accad_spinning_back_kick", "mixamo/Kicking", "mixamo/Chapa_Giratoria_2", "Idle"]
const _CLIPS_MIXAMO_DROP_KICK: PackedStringArray = ["mixamo/Drop_Kick", "mixamo/Flying_Kick", "Idle"]
const _CLIPS_MIXAMO_HURRICANE_KICK: PackedStringArray = ["mixamo/Hurricane_Kick", "mixamo/Flying_Kick", "Idle"]
const _CLIPS_MIXAMO_KNEE_JABS_UPPERCUT: PackedStringArray = ["mixamo/Knee_Jabs_To_Uppercut", "mixamo/Uppercut", "mixamo/Mma_Kick", "Idle"]
const _CLIPS_MIXAMO_SHOULDER_THROW: PackedStringArray = ["mixamo_overhaul/heavy_slam", "mixamo_overhaul/mutant_punch", "ual2/OverhandThrow", "Idle"]
const _CLIPS_MIXAMO_HEAVY_SLAM: PackedStringArray = ["mixamo_overhaul/heavy_slam", "mixamo_overhaul/mutant_punch", "mixamo/Hook_Punch", "Idle"]
const _CLIPS_MIXAMO_MUTANT_PUNCH: PackedStringArray = ["mixamo_overhaul/mutant_punch", "mixamo/Hook_Punch", "Idle"]
const _CLIPS_MIXAMO_MARTELO_KICK: PackedStringArray = ["mixamo_capoeira/martelo_2", "mixamo/Roundhouse_Kick", "Idle"]
const _CLIPS_MIXAMO_CHAPA_KICK: PackedStringArray = ["mixamo_capoeira/chapa_2", "mixamo/Mma_Kick", "Idle"]
const _CLIPS_MIXAMO_BENCAO_KICK: PackedStringArray = ["mixamo_capoeira/bencao", "mixamo/Mma_Kick", "Idle"]
const _CLIPS_MIXAMO_ARMADA_KICK: PackedStringArray = ["mixamo_capoeira/armada", "mixamo/Chapa_Giratoria_2", "Idle"]
const _CLIPS_MIXAMO_MEIA_LUA: PackedStringArray = ["mixamo_capoeira/meia_lua_de_compasso", "mixamo/Chapa_Giratoria_2", "Idle"]
const _CLIPS_MOCAP_TKD_JUMP_SPIN_KICK: PackedStringArray = ["cmu/tkd_jump_spin_kick", "mixamo/Hurricane_Kick", "Idle"]
const _CLIPS_MOCAP_TKD_SPIN_COMBO: PackedStringArray = ["cmu/tkd_spin_kick_combo", "mixamo/Kicking", "Idle"]
const _CLIPS_MOCAP_ACCAD_AXE_KICK: PackedStringArray = ["ext/accad_axe_kick", "mixamo_capoeira/chapa_2", "Idle"]
const _CLIPS_MOCAP_ACCAD_BODY_HOOK: PackedStringArray = ["ext/accad_body_hook_left", "mixamo/Body_Jab_Cross", "Idle"]
const _CLIPS_MOCAP_M2M_GROUND_POUND: PackedStringArray = ["ext/m2m_two_hand_overhead_slam", "mixamo_overhaul/heavy_slam", "Idle"]
const _CLIPS_MOCAP_M2M_JUMP_SLAM: PackedStringArray = ["ext/m2m_jump_attack_slam", "mixamo_overhaul/heavy_slam", "Idle"]
const _CLIPS_MIXAMO_SAND_KICK: PackedStringArray = ["ext/accad_push_kick_right", "mixamo/Mma_Kick", "mixamo/Side_Kick", "Idle"]
const _CLIPS_MIXAMO_DUCK_EVADE: PackedStringArray = ["ext/accad_duck_evade_left", "mixamo/Hook_Punch", "Idle"]
const _CLIPS_MIXAMO_HAND_CLAP: PackedStringArray = ["mixamo/Fighting_Idle", "Idle"]
const _CLIPS_HEAVY_TWO_HAND_OVERHEAD: PackedStringArray = ["ext/m2m_two_hand_overhead_slam", "mixamo_overhaul/heavy_slam", "Idle"]
const _CLIPS_HEAVY_TWO_HAND_SWING: PackedStringArray = ["ext/m2m_two_hand_horiz_swing", "mixamo/Mutant_Swiping", "Idle"]
const _CLIPS_HEAVY_BREACH_CHARGE: PackedStringArray = ["mixamo_overhaul/mutant_punch", "mixamo/Fighting_Idle", "Idle"]
const _CLIPS_HEAVY_QUAKE_BURST: PackedStringArray = ["ext/m2m_jump_attack_slam", "ext/m2m_two_hand_overhead_slam", "Idle"]
const _CLIPS_HEAVY_BACKFIST_AIR: PackedStringArray = ["ext/accad_backfist_right", "mixamo/Hook_Punch", "Idle"]
const _CLIPS_HEAVY_HOOK_DASH: PackedStringArray = ["ext/accad_hook_right", "mixamo/Hook_Punch", "Idle"]
const _CLIPS_HEAVY_UPPER_RUSH: PackedStringArray = ["ext/accad_uppercut_right", "mixamo/Uppercut", "Idle"]
const _CLIPS_AGILE_DOUBLE_KICK: PackedStringArray = ["ext/accad_double_kick", "mixamo/Side_Kick", "Idle"]
const _CLIPS_AGILE_AIR_FRONT_KICK: PackedStringArray = ["mixamo/Flying_Kick", "mixamo/Mma_Kick", "Idle"]
const _CLIPS_AGILE_RISING_KICK_LAUNCH: PackedStringArray = ["ext/accad_double_kick", "mixamo/Mma_Kick", "Idle"]
const _CLIPS_AGILE_RISING_SNAP_KICK: PackedStringArray = ["ext/accad_roundhouse_right", "mixamo/Roundhouse_Kick", "Idle"]
const _CLIPS_AGILE_DASH_UPPER_LAUNCH: PackedStringArray = ["ext/accad_uppercut_right", "mixamo/Uppercut", "Idle"]
const _CLIPS_AGILE_AIR_KICK_1: PackedStringArray = ["mixamo/Flying_Kick", "mixamo/Mma_Kick", "Idle"]
const _CLIPS_AGILE_AIR_KICK_2: PackedStringArray = ["mixamo/Side_Kick", "mixamo/Roundhouse_Kick", "Idle"]
const _CLIPS_AGILE_AIR_KICK_3: PackedStringArray = ["ext/accad_roundhouse_right", "mixamo/Roundhouse_Kick", "Idle"]
const _CLIPS_AGILE_AIR_AXE_DROP: PackedStringArray = ["ext/accad_axe_kick", "mixamo/Roundhouse_Kick", "Idle"]
const _CLIPS_AGILE_AIR_UPPERCUT: PackedStringArray = ["mixamo/Knee_Jabs_To_Uppercut", "ext/accad_uppercut_right", "mixamo/Uppercut", "Idle"]
const _CLIPS_BAL_SPIN_KICK: PackedStringArray = ["ext/m2m_kick_spin", "mixamo_capoeira/meia_lua_de_compasso", "Idle"]
const _CLIPS_BAL_PUSH_KICK: PackedStringArray = ["ext/accad_push_kick_right", "ext/m2m_kick_roundhouse", "Idle"]
const _CLIPS_BAL_ROUNDHOUSE_EXT: PackedStringArray = ["ext/accad_roundhouse_right", "mixamo/Roundhouse_Kick", "Idle"]
const _CLIPS_BAL_AIR_SIDE_KICK: PackedStringArray = ["ext/m2m_kick_side", "mixamo/Side_Kick", "Idle"]
const _CLIPS_BAL_HEEL_DROP_BOUNCE: PackedStringArray = ["ext/accad_axe_kick", "mixamo/Roundhouse_Kick", "Idle"]
const _CLIPS_BAL_DIVE_AXE_SLAM: PackedStringArray = ["ext/accad_axe_kick", "mixamo/Flying_Kick", "Idle"]
const _CLIPS_BAL_OVERHEAD_SMASH: PackedStringArray = ["ext/m2m_two_hand_overhead_slam", "mixamo_overhaul/heavy_slam", "Idle"]
const _CLIPS_MIXAMO_GUARD: PackedStringArray = ["mixamo/Center_Block", "ual2/Sword_Block", "Crouch_Idle", "Idle"]
const _CLIPS_MIXAMO_HIT_HEAD: PackedStringArray = ["mixamo/Head_Hit", "Hit_Head", "Hit_Chest"]
const _CLIPS_MIXAMO_HIT_BODY: PackedStringArray = ["mixamo/Standing_React_Large_From_Front", "mixamo/Hit_To_Body", "mixamo/Stomach_Hit", "Hit_Chest"]
const _CLIPS_MIXAMO_HIT_STOMACH: PackedStringArray = ["mixamo/Stomach_Hit", "mixamo/Kidney_Hit", "mixamo/Hit_To_Body", "Hit_Chest"]
const _CLIPS_MIXAMO_HIT_CRUMPLE: PackedStringArray = ["mixamo/Kidney_Hit", "mixamo/Stomach_Hit", "mixamo/Hit_To_Body", "Hit_Chest"]
const _CLIPS_MIXAMO_HIT_KNEEL: PackedStringArray = ["mixamo/Stomach_Hit", "mixamo/Kidney_Hit", "mixamo/Hit_To_Body"]
const _CLIPS_MIXAMO_HIT_KNOCKBACK: PackedStringArray = ["mixamo/Flying_Back_Death", "mixamo/Falling_Back_Death", "mixamo/Hit_To_Body"]
const _CLIPS_MIXAMO_HIT_LAUNCH: PackedStringArray = ["mixamo/Flying_Back_Death", "mixamo/Sweep_Fall", "mixamo_action_adventure/falling_idle"]
const _CLIPS_MIXAMO_HIT_AIR: PackedStringArray = ["mixamo/Hit_To_Body", "mixamo/Stomach_Hit", "mixamo/Kidney_Hit"]
const _CLIPS_MIXAMO_HIT_BOUNCE_COMPRESS: PackedStringArray = ["mixamo/Falling_Back_Death", "mixamo/Sweep_Fall"]
const _CLIPS_MIXAMO_HIT_BOUNCE: PackedStringArray = ["mixamo/Sweep_Fall", "mixamo/Flying_Back_Death", "mixamo/Falling_Back_Death"]
const _CLIPS_MIXAMO_HIT_WALL: PackedStringArray = ["mixamo/Standing_React_Large_From_Front", "mixamo/Hit_To_Body", "mixamo/Head_Hit"]
const _CLIPS_MIXAMO_HIT_SCREW_SPIN: PackedStringArray = ["mixamo_capoeira/au_to_role", "mixamo_capoeira/chapa_giratoria_2", "mixamo_action_adventure/falling_idle"]
const _CLIPS_MIXAMO_ESCAPE_BACKFLIP: PackedStringArray = ["mixamo_capoeira/macaco_side", "mixamo_capoeira/au", "mixamo/Kip_Up"]
const _CLIPS_MIXAMO_ESCAPE_TECH_STAND: PackedStringArray = ["mixamo/Kip_Up", "mixamo_action_adventure/falling_to_roll", "mixamo/Getting_Up"]
const _CLIPS_MIXAMO_DOWNED: PackedStringArray = ["mixamo/Falling_Back_Death", "Death01"]
const _CLIPS_MIXAMO_DOWNED_ALT: PackedStringArray = ["mixamo/Falling_Back_Death", "Death01"]
const _CLIPS_MIXAMO_GETUP: PackedStringArray = ["mixamo/Kip_Up", "mixamo_action_adventure/falling_to_roll", "ual2/LayToIdle", "Idle"]
const _CLIPS_MIXAMO_KIP_UP: PackedStringArray = ["mixamo/Kip_Up", "mixamo_action_adventure/falling_to_roll", "ual2/LayToIdle", "Idle"]
const _CLIPS_MIXAMO_DODGE_BACK: PackedStringArray = ["mixamo/Dodging_Back", "mixamo_action_adventure/falling_to_roll", "Roll"]

# Mixamo Core + Action Adventure + Overhaul Pack real-mocap combat stance, 3-body locomotion, jump, fall, land & roll pools
const _CLIPS_MIXAMO_IDLE: PackedStringArray = ["mixamo/Fighting_Idle", "mixamo_action_adventure/idle_2", "mixamo_action_adventure/idle", "Idle"]
const _CLIPS_MIXAMO_IDLE_AGILE: PackedStringArray = ["mixamo/Bouncing_Fight_Idle", "mixamo/Fighting_Idle", "mixamo_action_adventure/idle_2", "Idle"]
const _CLIPS_MIXAMO_WALK: PackedStringArray = ["mixamo_action_adventure/walking", "mixamo_action_adventure/running", "Walk", "Run"]
const _CLIPS_MIXAMO_RUN: PackedStringArray = ["mixamo_action_adventure/running", "mixamo_action_adventure/walking", "Run"]
const _CLIPS_MIXAMO_RUN_AGILE: PackedStringArray = ["mixamo_overhaul/fast_run", "mixamo_action_adventure/running", "Run"]
const _CLIPS_MIXAMO_RUN_HEAVY: PackedStringArray = ["mixamo_overhaul/heavy_jog", "mixamo_action_adventure/running", "Run"]
const _CLIPS_MIXAMO_SPRINT: PackedStringArray = ["mixamo_overhaul/fast_run", "mixamo_action_adventure/running", "Sprint", "Run"]
const _CLIPS_MIXAMO_BRAKE: PackedStringArray = ["mixamo_action_adventure/run_to_stop", "mixamo_action_adventure/hard_landing", "Run"]
const _CLIPS_MIXAMO_JUMP_START: PackedStringArray = ["mixamo_action_adventure/jumping_up", "mixamo_action_adventure/falling_idle", "Jump_Start", "Jump"]
const _CLIPS_MIXAMO_FALL_AIR: PackedStringArray = ["mixamo_action_adventure/falling_idle", "Jump_Idle", "Jump"]
const _CLIPS_MIXAMO_CHASE_AIR: PackedStringArray = ["mixamo/Flying_Kick", "mixamo_action_adventure/jumping_up", "mixamo_action_adventure/falling_idle", "Jump"]
const _CLIPS_MIXAMO_LAND: PackedStringArray = ["mixamo_overhaul/soft_landing", "mixamo_action_adventure/hard_landing", "Jump_Land", "Idle"]
const _CLIPS_MIXAMO_ROLL: PackedStringArray = ["mixamo_action_adventure/falling_to_roll", "mixamo/Kip_Up", "Roll"]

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
	["DEF-hips", "mixamorig_Hips", "mixamorig:Hips", "Hips", "J_Bip_C_Hips", "hips"],
	["DEF-spine.001", "mixamorig_Spine", "mixamorig:Spine", "Spine", "J_Bip_C_Spine", "spine.001"],
	["DEF-spine.002", "mixamorig_Spine1", "mixamorig:Spine1", "Chest", "J_Bip_C_Chest", "spine.002"],
	["DEF-spine.003", "mixamorig_Spine2", "mixamorig:Spine2", "UpperChest", "J_Bip_C_UpperChest", "spine.003"],
	["DEF-neck", "mixamorig_Neck", "mixamorig:Neck", "Neck", "J_Bip_C_Neck", "neck"],
	["DEF-head", "mixamorig_Head", "mixamorig:Head", "Head", "J_Bip_C_Head", "head"],
	["DEF-shoulder.L", "mixamorig_LeftShoulder", "mixamorig:LeftShoulder", "LeftShoulder", "J_Bip_L_Shoulder", "shoulder.L"],
	["DEF-upper_arm.L", "mixamorig_LeftArm", "mixamorig:LeftArm", "LeftUpperArm", "J_Bip_L_UpperArm", "upper_arm.L"],
	["DEF-forearm.L", "mixamorig_LeftForeArm", "mixamorig:LeftForeArm", "LeftLowerArm", "J_Bip_L_LowerArm", "forearm.L"],
	["DEF-hand.L", "mixamorig_LeftHand", "mixamorig:LeftHand", "LeftHand", "J_Bip_L_Hand", "hand.L"],
	["DEF-shoulder.R", "mixamorig_RightShoulder", "mixamorig:RightShoulder", "RightShoulder", "J_Bip_R_Shoulder", "shoulder.R"],
	["DEF-upper_arm.R", "mixamorig_RightArm", "mixamorig:RightArm", "RightUpperArm", "J_Bip_R_UpperArm", "upper_arm.R"],
	["DEF-forearm.R", "mixamorig_RightForeArm", "mixamorig:RightForeArm", "RightLowerArm", "J_Bip_R_LowerArm", "forearm.R"],
	["DEF-hand.R", "mixamorig_RightHand", "mixamorig:RightHand", "RightHand", "J_Bip_R_Hand", "hand.R"],
	["DEF-thigh.L", "mixamorig_LeftUpLeg", "mixamorig:LeftUpLeg", "LeftUpperLeg", "J_Bip_L_UpperLeg", "thigh.L"],
	["DEF-shin.L", "mixamorig_LeftLeg", "mixamorig:LeftLeg", "LeftLowerLeg", "J_Bip_L_LowerLeg", "shin.L"],
	["DEF-foot.L", "mixamorig_LeftFoot", "mixamorig:LeftFoot", "LeftFoot", "J_Bip_L_Foot", "foot.L"],
	["DEF-thigh.R", "mixamorig_RightUpLeg", "mixamorig:RightUpLeg", "RightUpperLeg", "J_Bip_R_UpperLeg", "thigh.R"],
	["DEF-shin.R", "mixamorig_RightLeg", "mixamorig:RightLeg", "RightLowerLeg", "J_Bip_R_LowerLeg", "shin.R"],
	["DEF-foot.R", "mixamorig_RightFoot", "mixamorig:RightFoot", "RightFoot", "J_Bip_R_Foot", "foot.R"],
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
var hit_duration: float = 0.36
var bound_compress_ratio: float = 0.0
var hit_state_id: int = 0
var active_move_id: String = ""
var direct_track_assembler: Object = null
var active_contact_limb: String = ""
var active_hit_zone: String = ""
var last_used_mocap_clip: bool = false
var last_used_mixamo_clip: bool = false
var _acc_head_attach: Node3D = null
var _last_attack_style: String = ""
var _last_phase: String = ""
var _last_move_id_eval: String = ""
var _last_hit_kind_eval: String = ""
var _hit_snap_pending: bool = false
var _snap_idle_next: bool = false
var _hit_alt_sign: float = 1.0
var _anim_player: AnimationPlayer = null
var _last_mixamo_clip: String = ""
var _mixamo_clip_elapsed: float = 0.0
var _loco_phase: float = 0.0
var _loco_clip: String = ""

# Zero-allocation pre-allocated 54-bone Hybrid Dead-Blending Inertialization (C1 Critically-Damped Spring!)
var _xfade_bone_count: int = 0
var _prev_frame_rot: Array[Quaternion] = []
var _prev_frame_pos: Array[Vector3] = []
var _prev_ang_vel: Array[Vector3] = []
var _prev_lin_vel: Array[Vector3] = []
var _off_rot_vec: Array[Vector3] = []
var _off_ang_vel: Array[Vector3] = []
var _off_pos: Array[Vector3] = []
var _off_lin_vel: Array[Vector3] = []
var _bone_part_group: PackedInt32Array = PackedInt32Array() # 0=hips, 1=spine/neck/head, 2=limbs
var _prev_frame_valid: bool = false
var _inert_active: bool = false
var _inert_mode: int = 0 # 0=general, 1=attack_entry, 2=hit, 3=bounce_compress, 4=post_attack_return
var _inert_hl_override: float = 0.0
var _xfade_active: bool = false
var _xfade_timer: float = 0.0
var _xfade_duration: float = 0.085
var _last_eval_state: int = -1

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
	return MOTION_LIBRARY_LOADER.retarget_glb_for_skeleton(
		glb_path,
		tgt_skel,
		skel_rel_path,
		filter_clips,
		loop_clips,
		30.0
	)

static func _ensure_mixamo_packs_for_bound_skeleton(ap: AnimationPlayer, skel: Skeleton3D) -> void:
	if ap == null or not is_instance_valid(ap) or skel == null:
		return
	var ap_root := _resolve_ap_root_safe(ap)
	var skel_rel := _compute_rel_path_safe(ap_root, skel)
	if (skel_rel == "" or skel_rel == "Rig/Skeleton3D") and MOTION_LIBRARY_LOADER.detect_skeleton_rig_convention(skel) == "def":
		MOTION_LIBRARY_LOADER.attach_to_player(ap, skel)
		attach_mixamo_action_adventure(ap)
		attach_external_cc0(ap)
		return

	# Modular v2 / mixamorig_* / J_Bip_* / remapped Armature/Skeleton3D:
	# Process-wide cached retarget of ALL libraries (base, ual2, kk, cmu, ext, mixamo, capoeira, action_adventure).
	MOTION_LIBRARY_LOADER.attach_all_to_player(ap, skel, true)

	if ap.has_animation_library("mixamo_capoeira") and not ap.has_animation("mixamo_capoeira/macaco_side"):
		var cap_lib := ap.get_animation_library("mixamo_capoeira")
		var hips_i := MOTION_LIBRARY_LOADER.resolve_bone_index(skel, "DEF-hips")
		var hips_ry := skel.get_bone_global_rest(hips_i).origin.y if hips_i >= 0 else 0.90
		var lua_i := MOTION_LIBRARY_LOADER.resolve_bone_index(skel, "DEF-upper_arm.L")
		var lua_rx := skel.get_bone_global_rest(lua_i).origin.x if lua_i >= 0 else 0.15
		var cache_key := "%s|%s|%d|%.3f|%.3f" % [
			skel_rel,
			MOTION_LIBRARY_LOADER.detect_skeleton_rig_convention(skel),
			skel.get_bone_count(),
			hips_ry,
			lua_rx,
		]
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

func set_archetype_profile(raw_profile: String) -> String:
	var low := raw_profile.strip_edges().to_lower()
	if low.contains("agile") or low.contains("날렵"):
		body_morph_profile = "body_agile"
	elif low.contains("heavy") or low.contains("뚱"):
		body_morph_profile = "body_heavy"
	elif low.contains("balanced") or low.contains("평범"):
		body_morph_profile = "body_balanced"
	else:
		body_morph_profile = raw_profile
	return body_morph_profile

func bind_skeleton(skel: Skeleton3D) -> void:
	_skeleton = skel
	_acc_head_attach = null
	_anim_player = null
	if skel == null:
		return
	_anim_player = _resolve_bound_anim_player(skel)
	if _anim_player != null and MOTION_LIBRARY_LOADER.is_humanoid_skeleton(skel):
		_ensure_mixamo_packs_for_bound_skeleton(_anim_player, skel)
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
	_alloc_xfade_buffers(skel)

func _alloc_xfade_buffers(skel: Skeleton3D) -> void:
	_prev_frame_valid = false
	_inert_active = false
	_inert_mode = 0
	_inert_hl_override = 0.0
	_xfade_active = false
	_xfade_timer = 0.0
	_xfade_duration = 0.085
	_last_eval_state = -1
	_last_move_id_eval = ""
	_last_hit_kind_eval = ""
	if skel == null:
		_xfade_bone_count = 0
		_prev_frame_rot.clear()
		_prev_frame_pos.clear()
		_prev_ang_vel.clear()
		_prev_lin_vel.clear()
		_off_rot_vec.clear()
		_off_ang_vel.clear()
		_off_pos.clear()
		_off_lin_vel.clear()
		_bone_part_group.clear()
		return
	var bc: int = skel.get_bone_count()
	_xfade_bone_count = bc
	_prev_frame_rot.resize(bc)
	_prev_frame_pos.resize(bc)
	_prev_ang_vel.resize(bc)
	_prev_lin_vel.resize(bc)
	_off_rot_vec.resize(bc)
	_off_ang_vel.resize(bc)
	_off_pos.resize(bc)
	_off_lin_vel.resize(bc)
	_bone_part_group.resize(bc)
	for bi in bc:
		var rest_xf: Transform3D = skel.get_bone_rest(bi)
		var rq: Quaternion = rest_xf.basis.orthonormalized().get_rotation_quaternion()
		var rp: Vector3 = rest_xf.origin
		_prev_frame_rot[bi] = rq
		_prev_frame_pos[bi] = rp
		_prev_ang_vel[bi] = Vector3.ZERO
		_prev_lin_vel[bi] = Vector3.ZERO
		_off_rot_vec[bi] = Vector3.ZERO
		_off_ang_vel[bi] = Vector3.ZERO
		_off_pos[bi] = Vector3.ZERO
		_off_lin_vel[bi] = Vector3.ZERO
		var bn_low: String = skel.get_bone_name(bi).to_lower()
		if bn_low.contains("hips") or bn_low.contains("pelvis"):
			_bone_part_group[bi] = 0
		elif bn_low.contains("spine") or bn_low.contains("chest") or bn_low.contains("neck") or bn_low.contains("head"):
			_bone_part_group[bi] = 1
		else:
			_bone_part_group[bi] = 2

static func _quat_to_scaled_axis(q_in: Quaternion) -> Vector3:
	var q: Quaternion = q_in.normalized()
	if q.w < 0.0:
		q = -q
	var sin_half_sq: float = q.x * q.x + q.y * q.y + q.z * q.z
	if sin_half_sq < 1e-10:
		return Vector3(q.x * 2.0, q.y * 2.0, q.z * 2.0)
	var sin_half: float = sqrt(sin_half_sq)
	var angle: float = 2.0 * atan2(sin_half, clampf(q.w, -1.0, 1.0))
	var scale: float = angle / sin_half
	return Vector3(q.x * scale, q.y * scale, q.z * scale)

static func _scaled_axis_to_quat(v: Vector3) -> Quaternion:
	var angle: float = v.length()
	if angle < 1e-6:
		return Quaternion(v.x * 0.5, v.y * 0.5, v.z * 0.5, 1.0).normalized()
	var half: float = angle * 0.5
	var s: float = sin(half) / angle
	return Quaternion(v.x * s, v.y * s, v.z * s, cos(half)).normalized()

func _pick_xfade_duration(prev_state: int, next_state: int, in_hit: bool) -> float:
	if bound_compress_ratio > 0.001 and in_hit:
		return 0.024
	if in_hit or next_state == 9:
		return 0.055
	if prev_state == 4 and next_state == 4:
		return 0.064 # Organic ATTACK->ATTACK follow-through-to-windup continuity (0.058..0.074s)!
	if next_state == 4:
		return 0.038 # Snappy first-hit startup!
	if next_state == 5:
		return 0.045 # Crisp aerial/ground chase-dash entry!
	if prev_state == 4 or prev_state == 9 or prev_state == 3:
		return 0.088 # Organic lingering inertia return to Idle/Move!
	return 0.082

func _pick_inert_mode(prev_state: int, next_state: int, in_hit: bool, hit_kind: String) -> int:
	if hit_kind == "ground_bounce" and bound_compress_ratio > 0.001:
		return 3 # Fast 0.024s bounce floor-slam compression snap
	if in_hit or next_state == 9 or next_state == 10:
		return 2 # Hit reaction (limbs 0.042 / spine 0.055 / hips 0.062)
	if prev_state == 4 and next_state == 4:
		return 6 # Combo chain ATTACK->ATTACK follow-through-to-windup handoff (limbs 0.058 / spine 0.066 / hips 0.074)!
	if next_state == 4 or next_state == 5:
		return 1 # Attack entry / CHASE_DASH cancel (limbs 0.036 / spine 0.054 / hips 0.068)
	if prev_state == 4 or prev_state == 9 or prev_state == 10 or prev_state == 3:
		return 4 # Post-attack / post-hit / brake return (0.080 ~ 0.095s)
	return 0 # General locomotion / guard / jump (0.075 ~ 0.090s)

func _get_part_half_life(mode: int, part_group: int) -> float:
	var hl: float = 0.082
	match mode:
		3: # Bounce Phase A floor slam compression
			hl = 0.024
		5: # Same-clip consecutive attack restart: crisp <= 0.045s all-part inertialization (0% rewind freeze!)
			if part_group == 2:
				hl = 0.028
			elif part_group == 1:
				hl = 0.036
			else:
				hl = 0.044
		6: # Combo chain ATTACK->ATTACK: organic follow-through momentum flowing smoothly into next windup!
			if part_group == 2:
				hl = 0.058
			elif part_group == 1:
				hl = 0.066
			else:
				hl = 0.074
		1: # First-hit attack entry / CHASE_DASH cancel: crisp limb snap + smooth spine/hips C1 carry!
			if part_group == 2:
				hl = 0.036
			elif part_group == 1:
				hl = 0.054
			else:
				hl = 0.068
		2: # Hit reaction
			if part_group == 2:
				hl = 0.042
			elif part_group == 1:
				hl = 0.055
			else:
				hl = 0.062
		4: # Post-attack / landing / brake / hit recovery return
			if part_group == 2:
				hl = 0.080
			elif part_group == 1:
				hl = 0.088
			else:
				hl = 0.095
		_: # General locomotion / guard / jump
			if part_group == 2:
				hl = 0.075
			elif part_group == 1:
				hl = 0.082
			else:
				hl = 0.090
	if _inert_hl_override > 0.001:
		hl = minf(hl, _inert_hl_override)
	return hl

func _capture_inertialization_offsets(mode: int) -> void:
	# Hybrid Dead-Blending Inertialization:
	# Computes offset from actual previous-frame pose to new target pose and injects 0.72-damped
	# clamped angular/linear velocity (<= 10.0 rad/s) so chained interrupts have ZERO 1-frame pop!
	if _skeleton == null or not _prev_frame_valid or _xfade_bone_count <= 0:
		return
	if _skeleton.get_bone_count() != _xfade_bone_count:
		return
	for bi in _xfade_bone_count:
		var cur_r: Quaternion = _prev_frame_rot[bi]
		var tgt_r: Quaternion = _skeleton.get_bone_pose_rotation(bi)
		var q_off: Quaternion = (cur_r * tgt_r.inverse()).normalized()
		if q_off.w < 0.0:
			q_off = -q_off
		_off_rot_vec[bi] = _quat_to_scaled_axis(q_off)
		var vel_damp: float = 0.45 if mode == 5 else 0.72
		var av: Vector3 = _prev_ang_vel[bi]
		var av_len: float = av.length()
		if av_len > 10.0:
			av = av * (10.0 / av_len)
		_off_ang_vel[bi] = av * vel_damp

		var cur_p: Vector3 = _prev_frame_pos[bi]
		var tgt_p: Vector3 = _skeleton.get_bone_pose_position(bi)
		_off_pos[bi] = cur_p - tgt_p
		var lv: Vector3 = _prev_lin_vel[bi]
		var lv_len: float = lv.length()
		if lv_len > 6.0:
			lv = lv * (6.0 / lv_len)
		_off_lin_vel[bi] = lv * vel_damp
	_inert_mode = mode
	_inert_active = true
	_xfade_active = true
	_xfade_timer = 0.0
	_xfade_duration = _get_part_half_life(mode, 1)

func _apply_pose_xfade(delta: float, fast_combat: bool = false, is_attack_active: bool = false) -> void:
	if _skeleton == null or _xfade_bone_count <= 0:
		return
	if _skeleton.get_bone_count() != _xfade_bone_count:
		_inert_active = false
		_xfade_active = false
		return
	var safe_dt: float = clampf(delta, 0.001, 0.05)
	if _inert_active:
		_xfade_timer += safe_dt
		var max_r_err: float = 0.0
		var max_v_err: float = 0.0
		var max_p_err: float = 0.0
		for bi in _xfade_bone_count:
			var hl: float = _get_part_half_life(_inert_mode, _bone_part_group[bi])
			var y: float = 2.7725887 / maxf(hl, 0.012)
			var e: float = exp(-y * safe_dt)
			# Exact Critically-Damped Spring on rotational offset (scaled axis-angle)
			var xr: Vector3 = _off_rot_vec[bi]
			var vr: Vector3 = _off_ang_vel[bi]
			var j1r: Vector3 = vr + xr * y
			var xr_next: Vector3 = e * (xr + j1r * safe_dt)
			var vr_next: Vector3 = e * (vr - j1r * y * safe_dt)
			_off_rot_vec[bi] = xr_next
			_off_ang_vel[bi] = vr_next
			# Exact Critically-Damped Spring on positional offset (hips/root height continuity!)
			var xp: Vector3 = _off_pos[bi]
			var vp: Vector3 = _off_lin_vel[bi]
			var j1p: Vector3 = vp + xp * y
			var xp_next: Vector3 = e * (xp + j1p * safe_dt)
			var vp_next: Vector3 = e * (vp - j1p * y * safe_dt)
			_off_pos[bi] = xp_next
			_off_lin_vel[bi] = vp_next
			# Apply inertialized pose onto current target pose
			var tgt_r: Quaternion = _skeleton.get_bone_pose_rotation(bi)
			var final_r: Quaternion = (_scaled_axis_to_quat(xr_next) * tgt_r).normalized()
			_skeleton.set_bone_pose_rotation(bi, final_r)
			var tgt_p: Vector3 = _skeleton.get_bone_pose_position(bi)
			_skeleton.set_bone_pose_position(bi, tgt_p + xp_next)
			max_r_err = maxf(max_r_err, xr_next.length_squared())
			max_v_err = maxf(max_v_err, vr_next.length_squared())
			max_p_err = maxf(max_p_err, xp_next.length_squared())
		if max_r_err < 2.5e-7 and max_v_err < 2.5e-5 and max_p_err < 9.0e-8:
			_inert_active = false
			_xfade_active = false
	# Zero-allocation safety angular slew limiter (protects against any single-keyframe mocap spike)
	if _prev_frame_valid:
		var max_deg_per_sec: float = 2880.0 if is_attack_active else (1680.0 if fast_combat else 1320.0)
		var max_rad_step: float = deg_to_rad(max_deg_per_sec) * safe_dt
		for bi in _xfade_bone_count:
			var prev_r: Quaternion = _prev_frame_rot[bi]
			var cur_r: Quaternion = _skeleton.get_bone_pose_rotation(bi)
			var dot_v: float = prev_r.dot(cur_r)
			if dot_v < 0.0:
				cur_r = -cur_r
				dot_v = -dot_v
			var ang: float = 2.0 * acos(clampf(dot_v, 0.0, 1.0))
			if ang > max_rad_step and ang > 0.0001:
				_skeleton.set_bone_pose_rotation(bi, prev_r.slerp(cur_r, max_rad_step / ang))

func _record_prev_frame_pose(delta: float = 0.0166667) -> void:
	if _skeleton == null or _xfade_bone_count <= 0:
		return
	if _skeleton.get_bone_count() != _xfade_bone_count:
		return
	var inv_dt: float = 1.0 / clampf(delta, 0.004, 0.05)
	for bi in _xfade_bone_count:
		var cur_r: Quaternion = _skeleton.get_bone_pose_rotation(bi)
		var cur_p: Vector3 = _skeleton.get_bone_pose_position(bi)
		if _prev_frame_valid:
			var dq: Quaternion = (cur_r * _prev_frame_rot[bi].inverse()).normalized()
			if dq.w < 0.0:
				dq = -dq
			_prev_ang_vel[bi] = _quat_to_scaled_axis(dq) * inv_dt
			_prev_lin_vel[bi] = (cur_p - _prev_frame_pos[bi]) * inv_dt
		else:
			_prev_ang_vel[bi] = Vector3.ZERO
			_prev_lin_vel[bi] = Vector3.ZERO
		_prev_frame_rot[bi] = cur_r
		_prev_frame_pos[bi] = cur_p
	_prev_frame_valid = true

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
	_loco_phase = 0.0
	_loco_clip = ""
	_prev_frame_valid = false
	_xfade_active = false
	_xfade_timer = 0.0
	_last_eval_state = -1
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

static func resolve_body_morph_attack_style(
	body_morph_id: String,
	attack_id: String,
	resolved_style: String,
	weapon_archetype: String = "fist"
) -> String:
	if body_morph_id == "" or weapon_archetype == "sword" or weapon_archetype == "dual_sword":
		return resolved_style
	# Authoritative 3-Body × 2 (6 Dash Attacks) + Agile Air Combo Mixamo mocap routing:
	# Respect any unique Mixamo/mocap resolved_style assigned by BodyMorphData; only replace legacy non-Mixamo fallbacks!
	if attack_id == "d_c" or attack_id == "dash_c":
		if is_mixamo_style(resolved_style):
			return resolved_style
		match body_morph_id:
			"body_agile":
				return "mixamo_flying_kick"
			"body_balanced":
				return "mixamo_cross_punch"
			"body_heavy":
				return "heavy_hook_dash"
	elif attack_id == "d_x" or attack_id == "dash_x":
		if is_mixamo_style(resolved_style):
			return resolved_style
		match body_morph_id:
			"body_agile":
				return "agile_dash_upper_launch"
			"body_balanced":
				return "mixamo_drop_kick"
			"body_heavy":
				return "heavy_breach_charge"
	elif body_morph_id == "body_agile":
		if (attack_id == "air_x" or attack_id == "x_chase" or attack_id == "air_c_ext2") and not is_mixamo_style(resolved_style):
			return "agile_air_axe_drop"
		if attack_id == "air_c2" and not is_mixamo_style(resolved_style):
			return "agile_air_kick_2"
		if attack_id == "air_c" and not is_mixamo_style(resolved_style):
			return "agile_air_kick_1"
		if attack_id == "jw_agile_air_upper":
			return "agile_air_uppercut"
		if attack_id == "cx_branch" and not is_mixamo_style(resolved_style):
			return "agile_rising_kick_launch"
	elif body_morph_id == "body_balanced" and attack_id == "c3" and weapon_archetype == "fist" and resolved_style == "bounce_axe_slam":
		return "mixamo_hook_punch"
	return resolved_style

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
		"jw_agile_air_upper":
			return "agile_air_uppercut"
		"jw_bal_blowback":
			return "sword_slash_right" if is_sword else "mixamo_mma_kick"
		"jw_bal_dash_xc_hook":
			return "bounce_axe_slam" if is_sword else "mixamo_chapa_giratoria"
		"jw_bal_zx_hook":
			return "bounce_axe_slam" if is_sword else "mixamo_hook_punch"
		"jw_heavy_charge_homerun":
			return "overhead_slam" if is_sword else "mixamo_hook_punch"
		"jw_heavy_cmd_grab":
			return "mixamo_heavy_slam"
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
	return (
		style_name.begins_with("mixamo_")
		or style_name.begins_with("mocap_")
		or style_name.begins_with("agile_")
		or style_name.begins_with("bal_")
		or style_name.begins_with("heavy_")
	)

static func is_mixamo_clip_name(clip_name: String) -> bool:
	return (
		clip_name.begins_with("mixamo/")
		or clip_name.begins_with("mixamo_capoeira/")
		or clip_name.begins_with("mixamo_action_adventure/")
		or clip_name.begins_with("mixamo_overhaul/")
		or clip_name.begins_with("ext/")
		or clip_name == "cmu/tkd_jump_spin_kick"
		or clip_name == "cmu/tkd_spin_kick_combo"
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
		"mixamo_heavy_slam":
			return _CLIPS_MIXAMO_HEAVY_SLAM
		"mixamo_mutant_punch":
			return _CLIPS_MIXAMO_MUTANT_PUNCH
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
		"mocap_m2m_ground_pound", "heavy_ground_pound":
			return _CLIPS_MOCAP_M2M_GROUND_POUND
		"heavy_air_slam":
			return _CLIPS_MOCAP_M2M_JUMP_SLAM
		"agile_sand_kick":
			return _CLIPS_MIXAMO_SAND_KICK
		"bal_duck_hook":
			return _CLIPS_MIXAMO_HOOK_PUNCH
		"heavy_hand_clap":
			return _CLIPS_MIXAMO_HAND_CLAP
		"heavy_two_hand_overhead":
			return _CLIPS_HEAVY_TWO_HAND_OVERHEAD
		"heavy_two_hand_swing":
			return _CLIPS_HEAVY_TWO_HAND_SWING
		"heavy_breach_charge":
			return _CLIPS_HEAVY_BREACH_CHARGE
		"heavy_quake_burst":
			return _CLIPS_HEAVY_QUAKE_BURST
		"heavy_backfist_air":
			return _CLIPS_HEAVY_BACKFIST_AIR
		"heavy_hook_dash":
			return _CLIPS_HEAVY_HOOK_DASH
		"heavy_upper_rush":
			return _CLIPS_HEAVY_UPPER_RUSH
		"agile_double_kick":
			return _CLIPS_AGILE_DOUBLE_KICK
		"agile_air_front_kick":
			return _CLIPS_AGILE_AIR_FRONT_KICK
		"agile_rising_kick_launch":
			return _CLIPS_AGILE_RISING_KICK_LAUNCH
		"agile_rising_snap_kick":
			return _CLIPS_AGILE_RISING_SNAP_KICK
		"agile_dash_upper_launch":
			return _CLIPS_AGILE_DASH_UPPER_LAUNCH
		"agile_air_kick_1":
			return _CLIPS_AGILE_AIR_KICK_1
		"agile_air_kick_2":
			return _CLIPS_AGILE_AIR_KICK_2
		"agile_air_kick_3":
			return _CLIPS_AGILE_AIR_KICK_3
		"agile_air_axe_drop":
			return _CLIPS_AGILE_AIR_AXE_DROP
		"agile_air_uppercut":
			return _CLIPS_AGILE_AIR_UPPERCUT
		"bal_spin_kick":
			return _CLIPS_BAL_SPIN_KICK
		"bal_push_kick":
			return _CLIPS_BAL_PUSH_KICK
		"bal_roundhouse_ext":
			return _CLIPS_BAL_ROUNDHOUSE_EXT
		"bal_air_side_kick":
			return _CLIPS_BAL_AIR_SIDE_KICK
		"bal_heel_drop_bounce":
			return _CLIPS_BAL_HEEL_DROP_BOUNCE
		"bal_dive_axe_slam":
			return _CLIPS_BAL_DIVE_AXE_SLAM
		"bal_overhead_smash":
			return _CLIPS_BAL_OVERHEAD_SMASH
	return _CLIPS_MIXAMO_CROSS_PUNCH

func pick_base_clip_candidates(
	state: int,
	attack_phase: String,
	motion_style: String,
	weapon_archetype: String,
	hit_kind: String,
	is_on_floor: bool = true,
	move_speed_ratio: float = 1.0
) -> PackedStringArray:
	if hit_kind != "":
		if body_morph_profile != "":
			match hit_kind:
				"light":
					return _CLIPS_MIXAMO_HIT_HEAD
				"body_crumple":
					return _CLIPS_MIXAMO_HIT_CRUMPLE
				"low_stagger":
					return _CLIPS_MIXAMO_HIT_STOMACH
				"heavy":
					return _CLIPS_MIXAMO_HIT_BODY
				"kneel":
					return _CLIPS_MIXAMO_HIT_KNEEL
				"knockback":
					return _CLIPS_MIXAMO_HIT_KNOCKBACK
				"launch", "otg_lift":
					return _CLIPS_MIXAMO_HIT_LAUNCH
				"air_hit":
					return _CLIPS_MIXAMO_HIT_AIR
				"ground_bounce":
					# Phase A (floor compression) & floor safety fallback -> supine slam/sprawl; Phase B airborne ONLY -> Flying_Back_Death!
					if bound_compress_ratio > 0.001 or is_on_floor:
						return _CLIPS_MIXAMO_HIT_BOUNCE_COMPRESS
					return _CLIPS_MIXAMO_HIT_BOUNCE
				"wall_splat":
					return _CLIPS_MIXAMO_HIT_WALL
				"screw_spin":
					return _CLIPS_MIXAMO_HIT_SCREW_SPIN
				"escape_backflip":
					return _CLIPS_MIXAMO_ESCAPE_BACKFLIP
				"escape_tech_stand":
					return _CLIPS_MIXAMO_ESCAPE_TECH_STAND
				"downed", "hard_knockdown":
					return _CLIPS_MIXAMO_DOWNED
		match hit_kind:
			"light", "body_crumple", "low_stagger":
				return _CLIPS_HIT_LIGHT
			"heavy":
				return _CLIPS_HIT_HEAVY
			"kneel":
				return _CLIPS_HIT_KNEEL
			"downed", "hard_knockdown", "screw_slide":
				return _CLIPS_HIT_DOWNED
			"launch", "otg_lift", "knockback", "air_hit", "screw_spin", "escape_backflip":
				return _CLIPS_JUMP_HIT
			"wall_splat", "ground_bounce", "escape_tech_stand":
				return _CLIPS_IDLE_HIT

	var low_style: String = motion_style.to_lower()
	if state == 8 and body_morph_profile != "" and low_style != "guard_counter":
		return _CLIPS_MIXAMO_GUARD
	if state == 8 or low_style == "guard_counter":
		return _CLIPS_GUARD_COUNTER
	if body_morph_profile != "":
		match low_style:
			"dodge_backward", "backdash", "dodging_back":
				return _CLIPS_MIXAMO_DODGE_BACK
			"kip_up":
				return _CLIPS_MIXAMO_KIP_UP
			"roll", "ukemi", "wakeup_roll", "dodge", "dodge_forward", "dodge_left", "dodge_right":
				return _CLIPS_MIXAMO_KIP_UP if body_morph_profile == "body_agile" else _CLIPS_MIXAMO_ROLL
			"getup", "getting_up":
				return _CLIPS_MIXAMO_KIP_UP if body_morph_profile == "body_agile" else _CLIPS_MIXAMO_GETUP
			"jump_start", "jumping_up":
				return _CLIPS_MIXAMO_JUMP_START
			"jump", "jump_air", "idle_air", "dash_air", "fall", "falling", "falling_idle":
				return _CLIPS_MIXAMO_FALL_AIR
			"land", "jump_land", "hard_landing":
				return _CLIPS_MIXAMO_LAND
		if state == 14:
			return _CLIPS_MIXAMO_KIP_UP if body_morph_profile == "body_agile" else _CLIPS_MIXAMO_ROLL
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
			1: # MOVE (Walk / Run / Airborne) — 3-Body separated locomotion clips!
				if not is_on_floor:
					return _CLIPS_MIXAMO_FALL_AIR
				if low_style == "walk" or (move_speed_ratio > 0.02 and move_speed_ratio < 0.62):
					return _CLIPS_MIXAMO_WALK
				if body_morph_profile == "body_agile":
					return _CLIPS_MIXAMO_RUN_AGILE
				elif body_morph_profile == "body_heavy":
					return _CLIPS_MIXAMO_RUN_HEAVY
				return _CLIPS_MIXAMO_RUN
			2, 5: # DASH / CHASE_DASH (Sprint / Backdash / Forward Aerial Chase-Rush!) — 3-Body separated!
				if not is_on_floor:
					return _CLIPS_MIXAMO_CHASE_AIR if state == 5 else _CLIPS_MIXAMO_FALL_AIR
				if low_style == "dodge_backward" or low_style == "backdash" or low_style == "dodging_back":
					return _CLIPS_MIXAMO_DODGE_BACK
				if body_morph_profile == "body_agile":
					return _CLIPS_MIXAMO_RUN_AGILE
				elif body_morph_profile == "body_heavy":
					return _CLIPS_MIXAMO_RUN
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

static func _recovery_snap_u(p: float, hold_frac: float = 0.14) -> float:
	# Organic C1 follow-through settle (gentle momentum glide 0.00->0.08, NEVER a statue freeze!) then smooth ease-out return
	var pc: float = clampf(p, 0.0, 1.0)
	var hf: float = maxf(hold_frac, 0.01)
	if pc <= hf:
		var q: float = pc / hf
		return 0.08 * q * q
	var raw: float = clampf((pc - hf) / maxf(1.0 - hf, 0.01), 0.0, 1.0)
	var smooth: float = raw * raw * (3.0 - 2.0 * raw)
	return lerpf(0.08, 1.0, lerpf(raw, smooth, 0.72))


func _get_active_mixamo_clip() -> String:
	if (_anim_player == null or not is_instance_valid(_anim_player) or _anim_player.is_queued_for_deletion()) and _skeleton != null and is_instance_valid(_skeleton):
		_anim_player = _resolve_bound_anim_player(_skeleton)
		if _anim_player != null and MOTION_LIBRARY_LOADER.is_humanoid_skeleton(_skeleton):
			_ensure_mixamo_packs_for_bound_skeleton(_anim_player, _skeleton)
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

# Pre-cached 5-point normalized curves [windup_start, windup_end, active_start, active_end, rec_end]
# Recalibrated Round 3 from measured bone-extension peaks so EVERY phase stays <= 1.65x effective playback speed!
static var _DEFAULT_MIXAMO_ATTACK_WINDOW: PackedFloat32Array = PackedFloat32Array([0.14, 0.28, 0.28, 0.38, 0.62])
static var _MIXAMO_ATTACK_WINDOWS: Dictionary = {
	"mixamo/Lead_Jab": PackedFloat32Array([0.13, 0.22, 0.22, 0.30, 0.46]),
	"mixamo/Cross_Punch": PackedFloat32Array([0.37, 0.46, 0.46, 0.54, 0.72]),
	"mixamo/Hook_Punch": PackedFloat32Array([0.31, 0.46, 0.46, 0.54, 0.74]),
	"mixamo/Uppercut": PackedFloat32Array([0.14, 0.30, 0.30, 0.42, 0.72]),
	"mixamo/Roundhouse_Kick": PackedFloat32Array([0.24, 0.34, 0.34, 0.42, 0.56]),
	"mixamo/Mma_Kick": PackedFloat32Array([0.26, 0.36, 0.36, 0.45, 0.68]),
	"mixamo/Chapa_Giratoria_2": PackedFloat32Array([0.54, 0.70, 0.70, 0.79, 0.99]),
	"mixamo/Flying_Kick": PackedFloat32Array([0.10, 0.19, 0.19, 0.29, 0.48]),
	"mixamo_overhaul/heavy_slam": PackedFloat32Array([0.16, 0.34, 0.34, 0.44, 0.70]),
	"mixamo_overhaul/mutant_punch": PackedFloat32Array([0.06, 0.22, 0.22, 0.35, 0.68]),
	"mixamo/Mutant_Swiping": PackedFloat32Array([0.22, 0.36, 0.36, 0.44, 0.64]),
	"mixamo/Elbow_Punch": PackedFloat32Array([0.10, 0.20, 0.20, 0.28, 0.48]),
	"mixamo/Body_Jab_Cross": PackedFloat32Array([0.07, 0.16, 0.16, 0.23, 0.41]),
	"mixamo/Side_Kick": PackedFloat32Array([0.16, 0.29, 0.29, 0.44, 0.66]),
	"mixamo/Kicking": PackedFloat32Array([0.36, 0.48, 0.48, 0.55, 0.71]),
	"mixamo/Drop_Kick": PackedFloat32Array([0.28, 0.41, 0.41, 0.48, 0.66]),
	"mixamo/Hurricane_Kick": PackedFloat32Array([0.36, 0.45, 0.45, 0.53, 0.65]),
	"mixamo/Knee_Jabs_To_Uppercut": PackedFloat32Array([0.545, 0.605, 0.605, 0.655, 0.755]),
	"mixamo/Shoulder_Throw_Aggressor": PackedFloat32Array([0.26, 0.33, 0.33, 0.37, 0.47]),
	"mixamo_capoeira/martelo_2": PackedFloat32Array([0.18, 0.31, 0.31, 0.42, 0.65]),
	"mixamo_capoeira/chapa_2": PackedFloat32Array([0.18, 0.34, 0.34, 0.48, 0.74]),
	"mixamo_capoeira/bencao": PackedFloat32Array([0.06, 0.17, 0.17, 0.27, 0.53]),
	"mixamo_capoeira/armada": PackedFloat32Array([0.22, 0.34, 0.34, 0.43, 0.68]),
	"mixamo_capoeira/meia_lua_de_compasso": PackedFloat32Array([0.24, 0.38, 0.38, 0.47, 0.72]),
	"mixamo_capoeira/rasteira_1": PackedFloat32Array([0.14, 0.28, 0.28, 0.40, 0.54]),
	"cmu/tkd_jump_spin_kick": PackedFloat32Array([0.16, 0.32, 0.32, 0.44, 0.72]),
	"cmu/tkd_spin_kick_combo": PackedFloat32Array([0.16, 0.32, 0.32, 0.44, 0.72]),
	"ext/accad_axe_kick": PackedFloat32Array([0.28, 0.50, 0.50, 0.65, 0.84]),
	"ext/accad_body_hook_left": PackedFloat32Array([0.12, 0.26, 0.26, 0.38, 0.68]),
	"ext/accad_duck_evade_left": PackedFloat32Array([0.20, 0.44, 0.44, 0.54, 0.72]),
	"ext/m2m_attack_ground_pound": PackedFloat32Array([0.02, 0.175, 0.175, 0.245, 0.335]),
	"ext/m2m_jump_attack_slam": PackedFloat32Array([0.20, 0.44, 0.44, 0.54, 0.79]),
	"ext/m2m_two_hand_overhead_slam": PackedFloat32Array([0.06, 0.30, 0.30, 0.43, 0.74]),
	"ext/m2m_two_hand_horiz_swing": PackedFloat32Array([0.04, 0.26, 0.26, 0.39, 0.80]),
	"ext/m2m_kick_breach": PackedFloat32Array([0.14, 0.34, 0.34, 0.45, 0.68]),
	"ext/m2m_power_burst_awaken": PackedFloat32Array([0.08, 0.19, 0.37, 0.425, 0.56]),
	"ext/accad_backfist_right": PackedFloat32Array([0.16, 0.30, 0.30, 0.41, 0.62]),
	"ext/accad_hook_right": PackedFloat32Array([0.16, 0.33, 0.33, 0.45, 0.76]),
	"ext/accad_uppercut_right": PackedFloat32Array([0.16, 0.36, 0.36, 0.50, 0.88]),
	"ext/accad_double_kick": PackedFloat32Array([0.14, 0.28, 0.28, 0.46, 0.74]),
	"ext/m2m_kick_front": PackedFloat32Array([0.14, 0.25, 0.25, 0.36, 0.60]),
	"ext/m2m_kick_spin": PackedFloat32Array([0.04, 0.24, 0.24, 0.35, 0.62]),
	"ext/accad_push_kick_right": PackedFloat32Array([0.16, 0.34, 0.34, 0.56, 0.88]),
	"ext/accad_roundhouse_right": PackedFloat32Array([0.01, 0.17, 0.17, 0.32, 0.66]),
	"ext/m2m_kick_side": PackedFloat32Array([0.10, 0.24, 0.24, 0.36, 0.62]),
	"ext/accad_spinning_back_kick": PackedFloat32Array([0.16, 0.35, 0.35, 0.48, 0.74]),
}

static func _is_locomotion_cycle_clip(c: String) -> bool:
	return (
		c == "mixamo_action_adventure/walking"
		or c == "mixamo_action_adventure/running"
		or c == "mixamo_overhaul/fast_run"
		or c == "mixamo_overhaul/heavy_jog"
	)

func _apply_heavy_hand_clap_overlay(attack_phase: String, phase_progress: float) -> void:
	# Grounded Fighting_Idle lower body + thunderous Hulk shockwave two-hand clap on upper body!
	# Windup (0..0.78) flings both arms wide open (±78 deg), late windup (0.78..1.0) accelerates forward,
	# Active (0.0..0.28) slams both palms tight together at center chest (+Z >= 0.40m, dist <= 0.16m) and holds impact!
	if _skeleton == null:
		return
	var pp: float = clampf(phase_progress, 0.0, 1.0)
	var sp_x: float = 0.0
	var ua_yaw: float = 0.0 # >0 = arms swung wide back, <0 = arms slammed forward-inward together
	var ua_drop: float = 0.20
	var fa_yaw: float = 0.36
	if attack_phase == "windup":
		if pp < 0.78:
			var t0: float = pp / 0.78
			var e0: float = t0 * t0 * (3.0 - 2.0 * t0)
			# Chest puffs back (-0.18), BOTH arms swing wide open horizontally (~±78 deg opening telegraph!)
			sp_x = lerpf(0.0, -0.18, e0)
			ua_yaw = lerpf(-0.35, 0.46, e0)
			ua_drop = lerpf(0.28, 0.14, e0)
			fa_yaw = lerpf(0.40, 0.18, e0)
			out_body_pos = Vector3(0.0, 0.0, lerpf(0.0, -0.06, e0))
		else:
			var t1: float = (pp - 0.78) / 0.22
			var e1: float = t1 * t1
			# Late windup explosive forward surge so hands are ALREADY rushing forward at active pp=0!
			sp_x = lerpf(-0.18, 0.02, e1)
			ua_yaw = lerpf(0.46, -0.68, e1)
			ua_drop = lerpf(0.14, 0.17, e1)
			fa_yaw = lerpf(0.18, 0.30, e1)
			out_body_pos = Vector3(0.0, 0.0, lerpf(-0.06, 0.04, e1))
	elif attack_phase == "active":
		# Crisp slam shut by pp=0.20 (hands clap dead center at +Z >= 0.40m, dist <= 0.14m) then crushing shockwave hold!
		var slam_t: float = clampf(pp / 0.20, 0.0, 1.0)
		var snap: float = 1.0 - pow(1.0 - slam_t, 2.2)
		sp_x = lerpf(0.02, 0.24, snap)
		ua_yaw = lerpf(-0.78, -1.42, snap)
		ua_drop = lerpf(0.17, 0.20, snap)
		fa_yaw = lerpf(0.32, 0.58, snap)
		out_body_pos = Vector3(0.0, 0.0, lerpf(0.04, 0.14, snap))
		out_contact_fit = 0.88
		out_contact_fit_max = 0.46
	else:
		# Elastic impact recoil bounce slightly outward then smooth settle to guard!
		var rec_e: float = _recovery_snap_u(pp, 0.12)
		sp_x = lerpf(0.24, 0.0, rec_e)
		ua_yaw = lerpf(-1.42, -0.58, rec_e)
		ua_drop = lerpf(0.20, 0.30, rec_e)
		fa_yaw = lerpf(0.58, 0.42, rec_e)
		out_body_pos = Vector3(0.0, 0.0, lerpf(0.14, 0.0, rec_e))
	_apply_rest_target(BoneSlot.HIPS, Vector3(0.08 if attack_phase == "active" else -0.05, 0.0, 0.0), 0.96)
	_apply_rest_target(BoneSlot.SPINE1, Vector3(sp_x * 0.25, 0.0, 0.0), 0.90)
	_apply_rest_target(BoneSlot.SPINE2, Vector3(sp_x * 0.35, 0.0, 0.0), 0.92)
	_apply_rest_target(BoneSlot.SPINE3, Vector3(sp_x * 0.40, 0.0, 0.0), 0.94)
	_apply_rest_target(BoneSlot.SHOULDER_L, Vector3(0.0, ua_yaw * 0.18, 0.0), 0.88)
	_apply_rest_target(BoneSlot.SHOULDER_R, Vector3(0.0, -ua_yaw * 0.18, 0.0), 0.88)
	_apply_rest_target(BoneSlot.UARM_L, Vector3(0.0, ua_yaw, -ua_drop), 0.98)
	_apply_rest_target(BoneSlot.UARM_R, Vector3(0.0, -ua_yaw, ua_drop), 0.98)
	_apply_rest_target(BoneSlot.FARM_L, Vector3(0.0, -fa_yaw, 0.0), 0.96)
	_apply_rest_target(BoneSlot.FARM_R, Vector3(0.0, fa_yaw, 0.0), 0.96)
	_apply_rest_target(BoneSlot.HAND_L, Vector3(0.0, 0.0, 0.20), 0.85)
	_apply_rest_target(BoneSlot.HAND_R, Vector3(0.0, 0.0, -0.20), 0.85)

func _apply_bal_duck_hook_overlay(attack_phase: String, phase_progress: float) -> void:
	# Authentic boxer low ducking slip (hips_y -0.14m + knee crouch + spine forward lean +0.22 rad) during Windup,
	# rising explosively out of the duck into Hook_Punch on Active with feet firmly planted!
	if _skeleton == null:
		return
	var pp: float = clampf(phase_progress, 0.0, 1.0)
	var dip: float = 0.0
	if attack_phase == "windup":
		dip = sin(clampf(pp, 0.0, 1.0) * PI * 0.5)
	elif attack_phase == "active":
		dip = 1.0 - clampf(pp / 0.45, 0.0, 1.0)
		dip = dip * dip
	if dip <= 0.002:
		return
	var hips_idx: int = _bone_idx[BoneSlot.HIPS]
	if hips_idx >= 0:
		var cur_hp: Vector3 = _skeleton.get_bone_pose_position(hips_idx)
		var down_delta: Vector3 = _parent_rest_g_inv[BoneSlot.HIPS] * Vector3(0.0, -0.14 * dip, 0.0)
		_skeleton.set_bone_pose_position(hips_idx, cur_hp + down_delta)
	var lean_x: float = 0.22 * dip
	_apply_rest_target(BoneSlot.SPINE1, Vector3(lean_x * 0.35, 0.0, 0.0), 0.55 * dip)
	_apply_rest_target(BoneSlot.SPINE2, Vector3(lean_x * 0.45, 0.0, 0.0), 0.60 * dip)
	_apply_rest_target(BoneSlot.SPINE3, Vector3(lean_x * 0.45, 0.0, 0.0), 0.55 * dip)
	# Bend knees proportionally to the -0.14m hips dip so feet stay flat on the floor (zero floor sink!)
	_apply_rest_target(BoneSlot.THIGH_L, Vector3(-0.52 * dip, 0.0, 0.08), 0.52 * dip)
	_apply_rest_target(BoneSlot.SHIN_L, Vector3(0.95 * dip, 0.0, 0.0), 0.52 * dip)
	_apply_rest_target(BoneSlot.THIGH_R, Vector3(-0.42 * dip, 0.0, -0.08), 0.52 * dip)
	_apply_rest_target(BoneSlot.SHIN_R, Vector3(0.88 * dip, 0.0, 0.0), 0.52 * dip)

func _apply_dash_brake_grounding(phase_progress: float) -> void:
	# Eliminates airborne float / ice-skating residue during grounded DC/DX Recovery:
	# pulls any elevated hips_y smoothly down to floor rest height as the plant foot brakes!
	if _skeleton == null:
		return
	var hips_idx: int = _bone_idx[BoneSlot.HIPS]
	if hips_idx < 0:
		return
	var cur_hp: Vector3 = _skeleton.get_bone_pose_position(hips_idx)
	var rest_hp: Vector3 = _local_rest_pos[BoneSlot.HIPS]
	var excess_y: float = cur_hp.y - rest_hp.y
	if excess_y > 0.02:
		var settle_w: float = clampf(phase_progress * 1.45, 0.25, 1.0)
		cur_hp.y = lerpf(cur_hp.y, rest_hp.y, settle_w)
		_skeleton.set_bone_pose_position(hips_idx, cur_hp)
	out_body_rot = Vector3.ZERO
	out_body_pos.y = 0.0

# Per-clip model-space Y counter-rotation (radians) so consecutive combo hits stay aligned forward along +Z
# without jarring 90°~160° sideways hips pops between clips! (Zero per-frame GC — static pre-cached Dictionary.)
static var _MIXAMO_CLIP_YAW_FIX: Dictionary = {
	"mixamo/Lead_Jab": 0.55,
	"mixamo/Cross_Punch": 0.46,
	"mixamo/Hook_Punch": 0.50,
	"mixamo/Uppercut": 0.56,
	"mixamo/Flying_Kick": 0.48,
	"mixamo/Mma_Kick": -0.34,
	"mixamo/Side_Kick": -0.22,
	"mixamo/Roundhouse_Kick": -0.26,
	"mixamo/Knee_Jabs_To_Uppercut": -0.58,
	"mixamo_overhaul/heavy_slam": 0.22,
	"mixamo_capoeira/martelo_2": 0.44,
	"ext/accad_backfist_right": -0.62,
	"ext/accad_hook_right": -0.40,
	"ext/accad_uppercut_right": -0.88,
	"ext/accad_double_kick": -0.54,
	"ext/accad_roundhouse_right": -0.34,
	"ext/accad_push_kick_right": 0.40,
	"ext/accad_spinning_back_kick": -0.22,
	"ext/m2m_kick_side": -0.48,
}

func _apply_clip_yaw_continuity(clip_name: String) -> void:
	if _skeleton == null or clip_name == "":
		return
	var yaw_fix: float = float(_MIXAMO_CLIP_YAW_FIX.get(clip_name, 0.0))
	if absf(yaw_fix) < 0.005:
		return
	var hips_bi: int = _bone_idx[BoneSlot.HIPS]
	if hips_bi < 0:
		return
	var q_yaw_local: Quaternion = _parent_rest_g_inv[BoneSlot.HIPS] * Quaternion(Vector3.UP, yaw_fix) * _parent_rest_g[BoneSlot.HIPS]
	_skeleton.set_bone_pose_rotation(hips_bi, (q_yaw_local * _skeleton.get_bone_pose_rotation(hips_bi)).normalized())

func _apply_bal_heel_drop_overlay(attack_phase: String, phase_progress: float) -> void:
	# Balanced X2: Rising high-knee hop in Windup -> snapping vertical downward heel-drop crush in Active!
	# Distinct from CCX's wide-arcing grounded Axe Kick while 100% physically honest for Ground Bounce!
	if _skeleton == null:
		return
	var pp: float = clampf(phase_progress, 0.0, 1.0)
	if attack_phase == "windup":
		var e: float = pp * pp * (3.0 - 2.0 * pp)
		out_body_pos = Vector3(0.0, 0.20 * sin(pp * PI * 0.65), lerpf(0.0, 0.08, e))
		out_body_rot = Vector3(lerpf(0.0, -0.14, e), lerpf(0.0, -0.22, e), 0.0)
		_apply_rest_target(BoneSlot.THIGH_R, Vector3(lerpf(-1.10, -1.78, e), 0.10, -0.14), 0.62 * e)
		_apply_rest_target(BoneSlot.SHIN_R, Vector3(lerpf(1.65, 0.95, e), 0.0, 0.0), 0.58 * e)
		_apply_rest_target(BoneSlot.THIGH_L, Vector3(-0.36 * e, 0.0, 0.12), 0.40 * e)
		_apply_rest_target(BoneSlot.SHIN_L, Vector3(0.68 * e, 0.0, 0.0), 0.40 * e)
	elif attack_phase == "active":
		var snap: float = 1.0 - pow(1.0 - pp, 2.0)
		out_body_pos = Vector3(0.0, lerpf(0.16, 0.0, snap), lerpf(0.10, 0.28, snap))
		out_body_rot = Vector3(lerpf(-0.10, 0.26, snap), lerpf(-0.14, 0.16, snap), 0.0)
		out_body_scale = Vector3(lerpf(0.96, 1.12, snap), lerpf(1.06, 0.88, snap), lerpf(0.96, 1.12, snap))
		_apply_rest_target(BoneSlot.SPINE2, Vector3(0.32 * snap, 0.0, 0.0), 0.55)
		_apply_rest_target(BoneSlot.SPINE3, Vector3(0.36 * snap, 0.0, 0.0), 0.55)
	else:
		var rec_e: float = _recovery_snap_u(pp, 0.12)
		out_body_pos = Vector3(0.0, 0.0, lerpf(0.24, 0.0, rec_e))
		out_body_rot = Vector3(lerpf(0.20, 0.0, rec_e), lerpf(0.12, 0.0, rec_e), 0.0)

func _apply_bal_dive_axe_overlay(attack_phase: String, phase_progress: float) -> void:
	# Balanced DX & DXC: Explosive forward-leaping meteor diving axe kick!
	# High athletic leap (+0.38m) arching back in Windup -> steep downward crashing heel slam onto floor in Active!
	if _skeleton == null:
		return
	var pp: float = clampf(phase_progress, 0.0, 1.0)
	if attack_phase == "windup":
		var e: float = sin(pp * PI * 0.5)
		out_body_pos = Vector3(0.0, 0.38 * e, lerpf(-0.04, 0.14, e))
		out_body_rot = Vector3(lerpf(0.0, -0.22, e), lerpf(0.0, -0.16, e), 0.0)
		out_body_scale = Vector3(0.94, 1.10, 0.94)
		_apply_rest_target(BoneSlot.THIGH_L, Vector3(-0.72 * e, 0.0, 0.14), 0.55 * e)
		_apply_rest_target(BoneSlot.SHIN_L, Vector3(1.28 * e, 0.0, 0.0), 0.55 * e)
	elif attack_phase == "active":
		var dive: float = 1.0 - pow(1.0 - pp, 1.9)
		out_body_pos = Vector3(0.0, lerpf(0.34, 0.0, dive), lerpf(0.14, 0.36, dive))
		out_body_rot = Vector3(lerpf(-0.16, 0.30, dive), lerpf(-0.10, 0.14, dive), 0.0)
		out_body_scale = Vector3(lerpf(0.95, 1.14, dive), lerpf(1.08, 0.86, dive), lerpf(0.95, 1.14, dive))
		_apply_rest_target(BoneSlot.SPINE2, Vector3(0.34 * dive, 0.0, 0.0), 0.58)
		_apply_rest_target(BoneSlot.SPINE3, Vector3(0.38 * dive, 0.0, 0.0), 0.58)
	else:
		var rec_e: float = _recovery_snap_u(pp, 0.14)
		out_body_pos = Vector3(0.0, 0.0, lerpf(0.28, 0.0, rec_e))
		out_body_rot = Vector3(lerpf(0.22, 0.0, rec_e), lerpf(0.10, 0.0, rec_e), 0.0)

func _apply_bal_overhead_smash_overlay(attack_phase: String, phase_progress: float) -> void:
	# Balanced ZX: Crisp MMA leaping overhead downward hammer-fist ground-bounce smash (emit_socket = right_hand)!
	# Windup coils athletically FORWARD with tucked mini-hop knees & clenched hammer-fist cocked tightly above brow (ZERO "만세" stretch!)
	if _skeleton == null:
		return
	var pp: float = clampf(phase_progress, 0.0, 1.0)
	if attack_phase == "windup":
		var e: float = pp * pp * (3.0 - 2.0 * pp)
		var hop: float = sin(pp * PI * 0.85)
		out_body_pos = Vector3(0.0, 0.16 * hop, lerpf(0.0, 0.04, e))
		out_body_rot = Vector3(lerpf(0.0, 0.10, e), lerpf(0.0, -0.24, e), 0.0)
		out_body_scale = Vector3(1.04, 0.94 + 0.10 * hop, 1.04)
		_apply_rest_target(BoneSlot.HIPS, Vector3(0.08 * e, -0.14 * e, 0.0), 0.72 * e)
		_apply_rest_target(BoneSlot.SPINE1, Vector3(0.08 * e, -0.10 * e, 0.0), 0.74 * e)
		_apply_rest_target(BoneSlot.SPINE2, Vector3(0.10 * e, -0.16 * e, 0.0), 0.78 * e)
		_apply_rest_target(BoneSlot.SPINE3, Vector3(0.08 * e, -0.20 * e, 0.0), 0.80 * e)
		_apply_rest_target(BoneSlot.HEAD, Vector3(-0.16 * e, 0.24 * e, 0.0), 0.78 * e)
		# Coiled MMA hammer-fist right above brow (external shoulder roll + sharp 95 deg elbow bend, ZERO wide surrender arms!) + tight left guard!
		_apply_rest_target(BoneSlot.SHOULDER_R, Vector3(0.0, 0.24, -0.20), 0.82 * e)
		_apply_rest_target(BoneSlot.UARM_R, Vector3(-1.05, 1.08, -0.78), 0.94 * e)
		_apply_rest_target(BoneSlot.FARM_R, Vector3(0.0, 1.65, 0.0), 0.92 * e)
		_apply_rest_target(BoneSlot.UARM_L, Vector3(-0.35, -1.14, -0.22), 0.88 * e)
		_apply_rest_target(BoneSlot.FARM_L, Vector3(0.0, -1.58, 0.0), 0.86 * e)
		# Tucked athletic mini-hop knees coiled to spring & smash down!
		_apply_rest_target(BoneSlot.THIGH_L, Vector3(-0.78, 0.0, 0.16), 0.76 * e)
		_apply_rest_target(BoneSlot.SHIN_L, Vector3(1.36, 0.0, 0.0), 0.74 * e)
		_apply_rest_target(BoneSlot.THIGH_R, Vector3(-0.62, 0.0, -0.16), 0.76 * e)
		_apply_rest_target(BoneSlot.SHIN_R, Vector3(1.18, 0.0, 0.0), 0.74 * e)
	elif attack_phase == "active":
		var slam: float = 1.0 - pow(1.0 - pp, 2.0)
		# Athletic ~42 deg total forward lean so arms reach STRAIGHT FORWARD-DOWN (+Z/-Y) into target, NEVER tucked into stomach!
		out_body_pos = Vector3(0.0, lerpf(0.04, -0.02, slam), lerpf(0.04, 0.26, slam))
		out_body_rot = Vector3(lerpf(-0.04, 0.14, slam), lerpf(-0.10, 0.22, slam), 0.0)
		out_body_scale = Vector3(lerpf(0.98, 1.12, slam), lerpf(1.04, 0.88, slam), lerpf(0.98, 1.12, slam))
		_apply_rest_target(BoneSlot.HIPS, Vector3(0.10 * slam, 0.12 * slam, 0.0), 0.68)
		_apply_rest_target(BoneSlot.SPINE1, Vector3(0.12 * slam, 0.10 * slam, 0.0), 0.76)
		_apply_rest_target(BoneSlot.SPINE2, Vector3(0.16 * slam, 0.14 * slam, 0.0), 0.80)
		_apply_rest_target(BoneSlot.SPINE3, Vector3(0.18 * slam, 0.18 * slam, 0.0), 0.82)
		_apply_rest_target(BoneSlot.HEAD, Vector3(-0.22 * slam, -0.18 * slam, 0.0), 0.80)
		_apply_rest_target(BoneSlot.UARM_R, Vector3(lerpf(-1.05, 0.0, slam), lerpf(1.08, 1.48, slam), lerpf(-0.78, 0.06, slam)), 0.94)
		_apply_rest_target(BoneSlot.FARM_R, Vector3(0.0, lerpf(1.55, 0.12, slam), 0.0), 0.90)
		_apply_rest_target(BoneSlot.UARM_L, Vector3(lerpf(-0.35, 0.0, slam), lerpf(-1.14, -1.26, slam), lerpf(-0.22, -0.10, slam)), 0.84)
		_apply_rest_target(BoneSlot.FARM_L, Vector3(0.0, lerpf(-1.45, -0.18, slam), 0.0), 0.80)
		out_contact_fit = 0.92
		out_contact_fit_max = 0.48
	else:
		var rec_e: float = _recovery_snap_u(pp, 0.12)
		var hold_w: float = 1.0 - rec_e
		out_body_pos = Vector3(0.0, -0.02 * hold_w, lerpf(0.22, 0.0, rec_e))
		out_body_rot = Vector3(0.12 * hold_w, 0.14 * hold_w, 0.0)
		if hold_w > 0.02:
			_apply_rest_target(BoneSlot.SPINE2, Vector3(0.16 * hold_w, 0.0, 0.0), 0.62 * hold_w)
			_apply_rest_target(BoneSlot.UARM_R, Vector3(0.0, 1.38, 0.06), 0.68 * hold_w)

func _apply_heavy_two_hand_overhead_overlay(attack_phase: String, phase_progress: float) -> void:
	# Heavy X2: Wide-lunge clasped two-hand Titan Hammer Chop — forward-coiled Broly/Potemkin crown clasp (ZERO lean-back "만세"!)
	if _skeleton == null:
		return
	var pp: float = clampf(phase_progress, 0.0, 1.0)
	if attack_phase == "windup":
		var e: float = pp * pp * (3.0 - 2.0 * pp)
		out_body_pos = Vector3(0.0, -0.04 * e, lerpf(0.0, -0.04, e))
		out_body_rot = Vector3(0.08 * e, 0.0, 0.0)
		out_body_scale = Vector3(1.06, 0.94, 1.06)
		_apply_rest_target(BoneSlot.HIPS, Vector3(0.08 * e, 0.0, 0.0), 0.76 * e)
		_apply_rest_target(BoneSlot.SPINE1, Vector3(0.06 * e, 0.0, 0.0), 0.78 * e)
		_apply_rest_target(BoneSlot.SPINE2, Vector3(0.08 * e, 0.0, 0.0), 0.80 * e)
		_apply_rest_target(BoneSlot.SPINE3, Vector3(0.06 * e, 0.0, 0.0), 0.82 * e)
		_apply_rest_target(BoneSlot.HEAD, Vector3(-0.18 * e, 0.0, 0.0), 0.80 * e)
		# Elbows bent ~100 deg with external shoulder roll (-1.18 X) so BOTH massive fists clasp tightly ABOVE forehead/crown (Broly/Potemkin hammer coil!)
		_apply_rest_target(BoneSlot.SHOULDER_R, Vector3(0.0, 0.24, -0.24), 0.86 * e)
		_apply_rest_target(BoneSlot.UARM_R, Vector3(-1.18, 1.10, -0.76), 0.96 * e)
		_apply_rest_target(BoneSlot.FARM_R, Vector3(0.0, 1.76, 0.0), 0.95 * e)
		_apply_rest_target(BoneSlot.SHOULDER_L, Vector3(0.0, -0.24, 0.24), 0.86 * e)
		_apply_rest_target(BoneSlot.UARM_L, Vector3(-1.18, -1.10, 0.76), 0.96 * e)
		_apply_rest_target(BoneSlot.FARM_L, Vector3(0.0, -1.76, 0.0), 0.95 * e)
		# Wide loaded power-stance knees ready to smash!
		_apply_rest_target(BoneSlot.THIGH_L, Vector3(-0.54, 0.0, 0.24), 0.82 * e)
		_apply_rest_target(BoneSlot.SHIN_L, Vector3(0.92, 0.0, 0.0), 0.78 * e)
		_apply_rest_target(BoneSlot.THIGH_R, Vector3(-0.18, 0.0, -0.24), 0.82 * e)
		_apply_rest_target(BoneSlot.SHIN_R, Vector3(0.46, 0.0, 0.0), 0.78 * e)
	elif attack_phase == "active":
		var slam: float = 1.0 - pow(1.0 - pp, 2.0)
		# Crisp ~45 deg warrior forward lunge: BOTH fists drive OUT AND DOWN (+Z/+0.60m, -Y) toward target, BOTH feet grounded!
		out_body_pos = Vector3(0.0, lerpf(0.02, -0.02, slam), lerpf(0.04, 0.24, slam))
		out_body_rot = Vector3(lerpf(0.0, 0.12, slam), 0.0, 0.0)
		out_body_scale = Vector3(lerpf(1.0, 1.14, slam), lerpf(1.02, 0.86, slam), lerpf(1.0, 1.12, slam))
		_apply_rest_target(BoneSlot.HIPS, Vector3(0.10 * slam, 0.0, 0.0), 0.80)
		_apply_rest_target(BoneSlot.SPINE1, Vector3(0.14 * slam, 0.0, 0.0), 0.85)
		_apply_rest_target(BoneSlot.SPINE2, Vector3(0.18 * slam, 0.0, 0.0), 0.88)
		_apply_rest_target(BoneSlot.SPINE3, Vector3(0.20 * slam, 0.0, 0.0), 0.90)
		_apply_rest_target(BoneSlot.HEAD, Vector3(-0.24 * slam, 0.0, 0.0), 0.86)
		var ax: float = lerpf(-1.18, 0.0, slam)
		var ay: float = lerpf(1.10, 1.48, slam)
		var az: float = lerpf(-0.76, 0.02, slam)
		var fa: float = lerpf(1.68, 0.14, slam)
		_apply_rest_target(BoneSlot.UARM_R, Vector3(ax, ay, az), 0.96)
		_apply_rest_target(BoneSlot.FARM_R, Vector3(0.0, fa, 0.0), 0.92)
		_apply_rest_target(BoneSlot.UARM_L, Vector3(ax, -ay, -az), 0.96)
		_apply_rest_target(BoneSlot.FARM_L, Vector3(0.0, -fa, 0.0), 0.92)
		# Wide planted split-lunge (rear right foot planted solidly on ground!)
		_apply_rest_target(BoneSlot.THIGH_L, Vector3(-0.62, 0.0, 0.24), 0.84)
		_apply_rest_target(BoneSlot.SHIN_L, Vector3(0.92, 0.0, 0.0), 0.80)
		_apply_rest_target(BoneSlot.THIGH_R, Vector3(0.20, 0.0, -0.24), 0.84)
		_apply_rest_target(BoneSlot.SHIN_R, Vector3(0.22, 0.0, 0.0), 0.80)
		out_contact_fit = 0.90
		out_contact_fit_max = 0.46
	else:
		var rec_e: float = _recovery_snap_u(pp, 0.14)
		var hw: float = 1.0 - rec_e
		out_body_pos = Vector3(0.0, -0.02 * hw, lerpf(0.20, 0.0, rec_e))
		out_body_rot = Vector3(0.10 * hw, 0.0, 0.0)
		out_body_scale = Vector3.ONE.lerp(Vector3(1.10, 0.90, 1.10), hw)
		if hw > 0.02:
			_apply_rest_target(BoneSlot.SPINE2, Vector3(0.16 * hw, 0.0, 0.0), 0.72 * hw)
			_apply_rest_target(BoneSlot.UARM_R, Vector3(0.0, 1.40, 0.04), 0.74 * hw)
			_apply_rest_target(BoneSlot.UARM_L, Vector3(0.0, -1.40, -0.04), 0.74 * hw)
			_apply_rest_target(BoneSlot.THIGH_L, Vector3(-0.52, 0.0, 0.22), 0.68 * hw)
			_apply_rest_target(BoneSlot.SHIN_L, Vector3(0.80, 0.0, 0.0), 0.65 * hw)
			_apply_rest_target(BoneSlot.THIGH_R, Vector3(0.18, 0.0, -0.22), 0.68 * hw)

func _apply_heavy_ground_pound_overlay(attack_phase: String, phase_progress: float) -> void:
	# Heavy ZX: Colossal Hulk/Ben-style Wide Double-Fist Earth-Pound — forward-hunched gorilla coil (ZERO lean-back "만세"!)
	if _skeleton == null:
		return
	var pp: float = clampf(phase_progress, 0.0, 1.0)
	if attack_phase == "windup":
		var e: float = pp * pp * (3.0 - 2.0 * pp)
		out_body_pos = Vector3(0.0, -0.10 * e, -0.04 * e)
		out_body_rot = Vector3(0.16 * e, 0.0, 0.0)
		out_body_scale = Vector3(1.10, 0.90, 1.10)
		_apply_rest_target(BoneSlot.HIPS, Vector3(0.12 * e, 0.0, 0.0), 0.86 * e)
		_apply_rest_target(BoneSlot.SPINE1, Vector3(0.10 * e, 0.0, 0.0), 0.86 * e)
		_apply_rest_target(BoneSlot.SPINE2, Vector3(0.12 * e, 0.0, 0.0), 0.88 * e)
		_apply_rest_target(BoneSlot.SPINE3, Vector3(0.10 * e, 0.0, 0.0), 0.90 * e)
		_apply_rest_target(BoneSlot.HEAD, Vector3(-0.26 * e, 0.0, 0.0), 0.86 * e)
		# Forward-hunched Hulk/Ben gorilla earth-pound coil: wide flared elbows + sharply bent forearms lifting two boulder fists above brow/ears!
		_apply_rest_target(BoneSlot.SHOULDER_R, Vector3(0.0, 0.14, -0.26), 0.88 * e)
		_apply_rest_target(BoneSlot.UARM_R, Vector3(-1.32, 0.44, -0.78), 0.96 * e)
		_apply_rest_target(BoneSlot.FARM_R, Vector3(0.0, 1.66, 0.0), 0.96 * e)
		_apply_rest_target(BoneSlot.SHOULDER_L, Vector3(0.0, -0.14, 0.26), 0.88 * e)
		_apply_rest_target(BoneSlot.UARM_L, Vector3(-1.32, -0.44, 0.78), 0.96 * e)
		_apply_rest_target(BoneSlot.FARM_L, Vector3(0.0, -1.66, 0.0), 0.96 * e)
		# Deep wide sumo crouch loaded like a coiled spring!
		_apply_rest_target(BoneSlot.THIGH_L, Vector3(-0.72, 0.0, 0.44), 0.88 * e)
		_apply_rest_target(BoneSlot.SHIN_L, Vector3(1.24, 0.0, 0.0), 0.86 * e)
		_apply_rest_target(BoneSlot.THIGH_R, Vector3(-0.72, 0.0, -0.44), 0.88 * e)
		_apply_rest_target(BoneSlot.SHIN_R, Vector3(1.24, 0.0, 0.0), 0.86 * e)
	elif attack_phase == "active":
		var slam: float = 1.0 - pow(1.0 - pp, 2.2)
		# Low wide sumo-warrior earth-pound: torso ~55 deg forward, BOTH arms punching straight FORWARD-DOWN toward ground ahead!
		out_body_pos = Vector3(0.0, lerpf(0.04, -0.12, slam), lerpf(0.02, 0.18, slam))
		out_body_rot = Vector3(lerpf(0.0, 0.14, slam), 0.0, 0.0)
		out_body_scale = Vector3(lerpf(1.02, 1.18, slam), lerpf(1.02, 0.82, slam), lerpf(1.02, 1.16, slam))
		_apply_rest_target(BoneSlot.HIPS, Vector3(0.16 * slam, 0.0, 0.0), 0.90)
		_apply_rest_target(BoneSlot.SPINE1, Vector3(0.18 * slam, 0.0, 0.0), 0.92)
		_apply_rest_target(BoneSlot.SPINE2, Vector3(0.24 * slam, 0.0, 0.0), 0.94)
		_apply_rest_target(BoneSlot.SPINE3, Vector3(0.26 * slam, 0.0, 0.0), 0.95)
		_apply_rest_target(BoneSlot.HEAD, Vector3(-0.32 * slam, 0.0, 0.0), 0.90)
		# Wide double-fist slam uncoiling from gorilla brow-coil straight OUT AND DOWN toward floor in front of knees!
		var ax: float = lerpf(-1.32, 0.0, slam)
		var ay: float = lerpf(0.44, 1.32, slam)
		var az: float = lerpf(-0.78, 0.14, slam)
		var fa: float = lerpf(1.58, 0.10, slam)
		_apply_rest_target(BoneSlot.UARM_R, Vector3(ax, ay, az), 0.98)
		_apply_rest_target(BoneSlot.FARM_R, Vector3(0.0, fa, 0.0), 0.95)
		_apply_rest_target(BoneSlot.UARM_L, Vector3(ax, -ay, -az), 0.98)
		_apply_rest_target(BoneSlot.FARM_L, Vector3(0.0, -fa, 0.0), 0.95)
		_apply_rest_target(BoneSlot.THIGH_L, Vector3(-0.74, 0.0, 0.36), 0.90)
		_apply_rest_target(BoneSlot.SHIN_L, Vector3(1.18, 0.0, 0.0), 0.88)
		_apply_rest_target(BoneSlot.THIGH_R, Vector3(-0.68, 0.0, -0.36), 0.90)
		_apply_rest_target(BoneSlot.SHIN_R, Vector3(1.12, 0.0, 0.0), 0.88)
	else:
		var rec_e: float = _recovery_snap_u(pp, 0.16)
		var hw: float = 1.0 - rec_e
		out_body_pos = Vector3(0.0, -0.10 * hw, lerpf(0.16, 0.0, rec_e))
		out_body_rot = Vector3(0.12 * hw, 0.0, 0.0)
		out_body_scale = Vector3.ONE.lerp(Vector3(1.14, 0.86, 1.14), hw)
		if hw > 0.02:
			_apply_rest_target(BoneSlot.HIPS, Vector3(0.14 * hw, 0.0, 0.0), 0.80 * hw)
			_apply_rest_target(BoneSlot.SPINE2, Vector3(0.22 * hw, 0.0, 0.0), 0.82 * hw)
			_apply_rest_target(BoneSlot.UARM_R, Vector3(0.0, 1.26, 0.14), 0.84 * hw)
			_apply_rest_target(BoneSlot.UARM_L, Vector3(0.0, -1.26, -0.14), 0.84 * hw)
			_apply_rest_target(BoneSlot.THIGH_L, Vector3(-0.68, 0.0, 0.34), 0.80 * hw)
			_apply_rest_target(BoneSlot.SHIN_L, Vector3(1.10, 0.0, 0.0), 0.78 * hw)
			_apply_rest_target(BoneSlot.THIGH_R, Vector3(-0.62, 0.0, -0.34), 0.80 * hw)
			_apply_rest_target(BoneSlot.SHIN_R, Vector3(1.04, 0.0, 0.0), 0.78 * hw)

func _apply_heavy_breach_charge_overlay(attack_phase: String, phase_progress: float) -> void:
	# Heavy DX: Authentic Rushing Bulldozer Shoulder-Tackle / Brute Forward Lunge Ram (BOTH feet driving off ground!)
	if _skeleton == null:
		return
	var pp: float = clampf(phase_progress, 0.0, 1.0)
	if attack_phase == "windup":
		var e: float = pp * pp * (3.0 - 2.0 * pp)
		out_body_pos = Vector3(0.0, -0.06 * e, -0.08 * e)
		out_body_rot = Vector3(0.16 * e, -0.48 * e, 0.0)
		out_body_scale = Vector3(1.08, 0.92, 1.08)
		_apply_rest_target(BoneSlot.SPINE2, Vector3(0.22 * e, -0.34 * e, 0.0), 0.84 * e)
		_apply_rest_target(BoneSlot.SPINE3, Vector3(0.26 * e, -0.38 * e, 0.0), 0.86 * e)
		_apply_rest_target(BoneSlot.UARM_R, Vector3(0.0, 0.88, 0.72), 0.90 * e)
		_apply_rest_target(BoneSlot.FARM_R, Vector3(0.0, 1.65, 0.0), 0.90 * e)
		_apply_rest_target(BoneSlot.UARM_L, Vector3(0.0, -0.55, -0.78), 0.80 * e)
	elif attack_phase == "active":
		var ram: float = 1.0 - pow(1.0 - pp, 1.8)
		out_body_pos = Vector3(0.0, -0.03, lerpf(0.10, 0.36, ram))
		out_body_rot = Vector3(0.16, lerpf(0.25, 0.68, ram), -0.14)
		out_body_scale = Vector3(1.10, 0.94, 1.16)
		_apply_rest_target(BoneSlot.HIPS, Vector3(0.14, 0.32, -0.08), 0.86)
		_apply_rest_target(BoneSlot.SPINE2, Vector3(0.22, 0.40, -0.14), 0.92)
		_apply_rest_target(BoneSlot.SPINE3, Vector3(0.24, 0.46, -0.16), 0.94)
		_apply_rest_target(BoneSlot.HEAD, Vector3(-0.20, -0.74, 0.0), 0.90)
		_apply_rest_target(BoneSlot.SHOULDER_R, Vector3(0.0, 0.42, 0.10), 0.92)
		_apply_rest_target(BoneSlot.UARM_R, Vector3(0.0, 0.92, 0.68), 0.96)
		_apply_rest_target(BoneSlot.FARM_R, Vector3(0.0, 1.48, 0.0), 0.95)
		_apply_rest_target(BoneSlot.UARM_L, Vector3(0.0, 0.70, -0.62), 0.90)
		_apply_rest_target(BoneSlot.FARM_L, Vector3(0.0, -0.55, 0.0), 0.86)
		_apply_rest_target(BoneSlot.THIGH_L, Vector3(-0.68, 0.0, 0.18), 0.86)
		_apply_rest_target(BoneSlot.SHIN_L, Vector3(0.96, 0.0, 0.0), 0.84)
		_apply_rest_target(BoneSlot.THIGH_R, Vector3(0.28, 0.0, -0.18), 0.86)
		_apply_rest_target(BoneSlot.SHIN_R, Vector3(0.26, 0.0, 0.0), 0.84)
		out_contact_fit = 0.94
		out_contact_fit_max = 0.50
	else:
		var rec_e: float = _recovery_snap_u(pp, 0.14)
		var hw: float = 1.0 - rec_e
		out_body_pos = Vector3(0.0, 0.0, lerpf(0.28, 0.0, rec_e))
		out_body_rot = Vector3(0.12 * hw, 0.44 * hw, -0.08 * hw)
		if hw > 0.02:
			_apply_rest_target(BoneSlot.SPINE2, Vector3(0.18 * hw, 0.28 * hw, 0.0), 0.70 * hw)
			_apply_rest_target(BoneSlot.UARM_R, Vector3(0.0, 0.88, 0.68), 0.70 * hw)

func _apply_heavy_quake_burst_overlay(attack_phase: String, phase_progress: float) -> void:
	# Heavy ZXC Ultimate: Titanic Leaping Earthshaker Double-Fist Slam on ext/m2m_jump_attack_slam!
	# Windup soars SKY-HIGH with BOTH fists hoisted overhead -> Active plummets straight into earth crater!
	if _skeleton == null:
		return
	var pp: float = clampf(phase_progress, 0.0, 1.0)
	if attack_phase == "windup":
		var leap_arc: float = sin(clampf(pp, 0.0, 1.0) * PI * 0.82)
		out_body_pos = Vector3(0.0, 0.36 * leap_arc, lerpf(-0.06, 0.14, pp))
		out_body_rot = Vector3(-0.14 * leap_arc, 0.0, 0.0)
		out_body_scale = Vector3(0.95, 1.08, 0.95)
		if leap_arc > 0.10:
			_apply_rest_target(BoneSlot.UARM_R, Vector3(0.0, 0.24, -1.68), 0.72 * leap_arc)
			_apply_rest_target(BoneSlot.FARM_R, Vector3(0.0, 0.36, 0.0), 0.65 * leap_arc)
			_apply_rest_target(BoneSlot.UARM_L, Vector3(0.0, -0.24, 1.68), 0.72 * leap_arc)
			_apply_rest_target(BoneSlot.FARM_L, Vector3(0.0, -0.36, 0.0), 0.65 * leap_arc)
	elif attack_phase == "active":
		var crash: float = 1.0 - pow(1.0 - pp, 2.2)
		out_body_pos = Vector3(0.0, lerpf(0.16, -0.04, crash), lerpf(0.14, 0.30, crash))
		out_body_rot = Vector3(lerpf(0.0, 0.14, crash), 0.0, 0.0)
		out_body_scale = Vector3(lerpf(0.98, 1.18, crash), lerpf(1.04, 0.82, crash), lerpf(0.98, 1.16, crash))
		_apply_rest_target(BoneSlot.UARM_L, Vector3(0.0, lerpf(-0.75, -1.36, crash), lerpf(0.95, -0.05, crash)), 0.70)
		_apply_rest_target(BoneSlot.FARM_L, Vector3(0.0, -0.14, 0.0), 0.65)
		out_contact_fit = 0.88
		out_contact_fit_max = 0.48
	else:
		var rec_e: float = _recovery_snap_u(pp, 0.16)
		var hw: float = 1.0 - rec_e
		out_body_pos = Vector3(0.0, -0.03 * hw, lerpf(0.24, 0.0, rec_e))
		out_body_rot = Vector3(0.12 * hw, 0.0, 0.0)
		out_body_scale = Vector3.ONE.lerp(Vector3(1.12, 0.88, 1.12), hw)

func _apply_agile_air_uppercut_overlay(attack_phase: String, phase_progress: float) -> void:
	# Agile VXC (jw_agile_air_upper): 100% REAL Mixamo Knee_Jabs_To_Uppercut upper body (natural shoulders, spine, head, right rising uppercut!)
	# + clean subtle airborne Shoryuken tucked-knee lower body (right lead knee raised high matching right fist, left leg trailing!)
	if _skeleton == null:
		return
	var pp: float = clampf(phase_progress, 0.0, 1.0)
	if attack_phase == "windup":
		var e: float = pp * pp * (3.0 - 2.0 * pp)
		out_body_pos = Vector3(0.0, lerpf(0.0, -0.04, e), lerpf(0.0, 0.04, e))
		out_body_rot = Vector3(lerpf(0.0, 0.08, e), 0.0, 0.0)
		out_body_scale = Vector3(1.03, 0.96, 1.03)
		_apply_rest_target(BoneSlot.THIGH_R, Vector3(-0.92, 0.0, -0.10), 0.84 * e)
		_apply_rest_target(BoneSlot.SHIN_R, Vector3(1.52, 0.0, 0.0), 0.84 * e)
		_apply_rest_target(BoneSlot.THIGH_L, Vector3(-0.78, 0.0, 0.10), 0.84 * e)
		_apply_rest_target(BoneSlot.SHIN_L, Vector3(1.38, 0.0, 0.0), 0.84 * e)
	elif attack_phase == "active":
		var rise: float = 1.0 - pow(1.0 - pp, 1.8)
		out_body_pos = Vector3(0.0, lerpf(0.0, 0.24, rise), lerpf(0.04, 0.14, rise))
		out_body_rot = Vector3(lerpf(0.06, -0.08, rise), 0.0, 0.0)
		out_body_scale = Vector3(lerpf(1.02, 0.96, rise), lerpf(0.98, 1.06, rise), 1.0)
		# Classic Shoryuken right-knee drive matching right-fist rising uppercut!
		_apply_rest_target(BoneSlot.THIGH_R, Vector3(lerpf(-0.92, -1.32, rise), 0.0, -0.12), 0.88)
		_apply_rest_target(BoneSlot.SHIN_R, Vector3(lerpf(1.52, 1.72, rise), 0.0, 0.0), 0.88)
		_apply_rest_target(BoneSlot.THIGH_L, Vector3(lerpf(-0.78, -0.22, rise), 0.0, 0.10), 0.86)
		_apply_rest_target(BoneSlot.SHIN_L, Vector3(lerpf(1.38, 0.62, rise), 0.0, 0.0), 0.86)
	else:
		var rec_e: float = _recovery_snap_u(pp, 0.12)
		var hw: float = 1.0 - rec_e
		out_body_pos = Vector3(0.0, 0.20 * hw, 0.10 * hw)
		out_body_rot = Vector3(-0.06 * hw, 0.0, 0.0)
		if hw > 0.02:
			_apply_rest_target(BoneSlot.THIGH_R, Vector3(-1.10, 0.0, -0.12), 0.78 * hw)
			_apply_rest_target(BoneSlot.SHIN_R, Vector3(1.56, 0.0, 0.0), 0.78 * hw)
			_apply_rest_target(BoneSlot.THIGH_L, Vector3(-0.36, 0.0, 0.10), 0.74 * hw)
			_apply_rest_target(BoneSlot.SHIN_L, Vector3(0.76, 0.0, 0.0), 0.74 * hw)

func _apply_agile_air_tuck_overlay(support_is_left: bool, attack_phase: String, phase_progress: float) -> void:
	# Keeps Agile aerial kicks (Air C1 / Air C2 / Air C_ext1) looking genuinely airborne:
	# ONLY tucks the non-striking support leg cleanly beneath hips + slight athletic midair lean; 100% real mocap drives strike leg & upper body!
	if _skeleton == null:
		return
	var pp: float = clampf(phase_progress, 0.0, 1.0)
	var w: float = 1.0
	if attack_phase == "windup":
		w = lerpf(0.55, 0.92, pp)
	elif attack_phase == "recovery":
		w = lerpf(0.92, 0.45, pp)
	out_body_pos.y = 0.08 * w
	out_body_rot.x = 0.08 * w
	if support_is_left:
		_apply_rest_target(BoneSlot.THIGH_L, Vector3(-1.02, 0.0, 0.14), 0.88 * w)
		_apply_rest_target(BoneSlot.SHIN_L, Vector3(1.68, 0.0, 0.0), 0.88 * w)
	else:
		_apply_rest_target(BoneSlot.THIGH_R, Vector3(-1.02, 0.0, -0.14), 0.88 * w)
		_apply_rest_target(BoneSlot.SHIN_R, Vector3(1.68, 0.0, 0.0), 0.88 * w)

func _apply_agile_air_axe_overlay(attack_phase: String, phase_progress: float) -> void:
	# Agile Air X (air_x_slam): Real ext/accad_axe_kick + airborne tucked left support knee & steep diving downward heel-drop lean!
	if _skeleton == null:
		return
	var pp: float = clampf(phase_progress, 0.0, 1.0)
	if attack_phase == "windup":
		var e: float = sin(pp * PI * 0.5)
		out_body_pos = Vector3(0.0, 0.18 * e, 0.04 * e)
		out_body_rot = Vector3(-0.18 * e, 0.0, 0.0)
		_apply_rest_target(BoneSlot.THIGH_L, Vector3(-0.96, 0.0, 0.14), 0.86 * e)
		_apply_rest_target(BoneSlot.SHIN_L, Vector3(1.62, 0.0, 0.0), 0.86 * e)
	elif attack_phase == "active":
		var dive: float = 1.0 - pow(1.0 - pp, 1.8)
		out_body_pos = Vector3(0.0, lerpf(0.16, -0.06, dive), lerpf(0.04, 0.22, dive))
		out_body_rot = Vector3(lerpf(-0.14, 0.28, dive), 0.0, 0.0)
		_apply_rest_target(BoneSlot.THIGH_L, Vector3(-1.04, 0.0, 0.14), 0.88)
		_apply_rest_target(BoneSlot.SHIN_L, Vector3(1.68, 0.0, 0.0), 0.88)
	else:
		var rec_e: float = _recovery_snap_u(pp, 0.12)
		var hw: float = 1.0 - rec_e
		out_body_pos = Vector3(0.0, -0.04 * hw, 0.16 * hw)
		out_body_rot = Vector3(0.22 * hw, 0.0, 0.0)
		if hw > 0.02:
			_apply_rest_target(BoneSlot.THIGH_L, Vector3(-0.88, 0.0, 0.14), 0.72 * hw)
			_apply_rest_target(BoneSlot.SHIN_L, Vector3(1.48, 0.0, 0.0), 0.72 * hw)

func _apply_agile_rising_launch_overlay(attack_phase: String, phase_progress: float, hop_height: float = 0.16) -> void:
	# Subtle athletic rising spring arc for Agile real-mocap launchers (CX / X2 / DX) — 100% real mocap limbs!
	var pp: float = clampf(phase_progress, 0.0, 1.0)
	if attack_phase == "windup":
		var e: float = pp * pp * (3.0 - 2.0 * pp)
		out_body_pos = Vector3(0.0, -0.04 * e, lerpf(0.0, 0.04, e))
		out_body_scale = Vector3(1.04, 0.95, 1.04)
	elif attack_phase == "active":
		var arc: float = sin(pp * PI * 0.85)
		out_body_pos = Vector3(0.0, hop_height * arc, lerpf(0.04, 0.18, pp))
		out_body_scale = Vector3(0.96, 1.05, 0.96)
	else:
		var rec_e: float = _recovery_snap_u(pp, 0.12)
		var hw: float = 1.0 - rec_e
		out_body_pos = Vector3(0.0, hop_height * 0.35 * hw, 0.14 * hw)

func _apply_agile_sand_kick_overlay(attack_phase: String, phase_progress: float) -> void:
	# Agile ZC: Crisp low-angled forward sand-flick snap kick on ext/accad_push_kick_right (replaces capoeira floor handstand!)
	var pp: float = clampf(phase_progress, 0.0, 1.0)
	if attack_phase == "windup":
		var e: float = pp * pp * (3.0 - 2.0 * pp)
		out_body_pos = Vector3(0.0, -0.05 * e, 0.0)
		out_body_rot = Vector3(0.10 * e, 0.0, 0.0)
	elif attack_phase == "active":
		var snap: float = 1.0 - pow(1.0 - pp, 2.0)
		out_body_pos = Vector3(0.0, -0.05, lerpf(0.0, 0.14, snap))
		out_body_rot = Vector3(lerpf(0.10, -0.06, snap), 0.0, 0.0)
	else:
		var rec_e: float = _recovery_snap_u(pp, 0.12)
		var hw: float = 1.0 - rec_e
		out_body_pos = Vector3(0.0, -0.04 * hw, 0.10 * hw)

func _apply_hit_state_silhouette_overlay(
	hit_kind: String,
	state: int,
	clip_name: String,
	hit_progress: float,
	is_on_floor: bool,
	hit_intensity: float
) -> void:
	# Point 5: Unmistakable 0.1s instant-read silhouette differentiation for EVERY hit situation:
	# 1) light/low_stagger  2) heavy/body_crumple  3) kneel (gut-clutch buckled knee!)
	# 4) launch (arched-back rising)  5) air_hit (compact midair juggle curl + pulse!)
	# 6) ground_bounce (Stage 1 flat floor squash -> Stage 2 tumbling rebound ascent!)
	# 7) knockback (horizontal blown-back flight) / wall_splat (flat upright wall splat!)
	# 8) downed / hard_knockdown (100% flat sprawl on back -> clean Kip_Up!)
	if _skeleton == null:
		return
	if clip_name == "mixamo/Kip_Up" or clip_name == "mixamo/Getting_Up" or clip_name == "mixamo_action_adventure/falling_to_roll":
		return
	var hp: float = clampf(hit_progress, 0.0, 1.0)
	var inten: float = clampf(hit_intensity, 0.5, 1.5)
	var eff_kind: String = hit_kind
	if eff_kind == "" and state == 10:
		eff_kind = "downed"
	match eff_kind:
		"light":
			# Crisp standing head/shoulder snap recoil with alternating side flinch on consecutive hits!
			var snap: float = sin(clampf(hp / 0.55, 0.0, 1.0) * PI)
			out_body_rot = Vector3(-0.10 * snap * inten, _hit_alt_sign * 0.14 * snap, _hit_alt_sign * 0.08 * snap)
			out_body_pos = Vector3(0.0, 0.0, -0.08 * snap)
			_apply_rest_target(BoneSlot.HEAD, Vector3(-0.34 * snap, _hit_alt_sign * 0.24 * snap, 0.0), 0.72 * snap)
		"low_stagger":
			# Low hit gut-flinch inward bend (feet stay grounded!)
			var snap: float = sin(clampf(hp / 0.65, 0.0, 1.0) * PI)
			out_body_pos = Vector3(0.0, -0.05 * snap, -0.06 * snap)
			out_body_rot = Vector3(0.14 * snap, _hit_alt_sign * 0.10 * snap, 0.0)
			_apply_rest_target(BoneSlot.SPINE2, Vector3(0.24 * snap, 0.0, 0.0), 0.68 * snap)
			_apply_rest_target(BoneSlot.HEAD, Vector3(0.28 * snap, 0.0, 0.0), 0.65 * snap)
		"heavy":
			# Heavy standing chest-blast stagger: deep upper-body whip-back + wider staggered stance!
			var w: float = sin(clampf(hp / 0.85, 0.0, 1.0) * PI)
			out_body_pos = Vector3(0.0, -0.04 * w, -0.18 * w)
			out_body_rot = Vector3(-0.22 * w, _hit_alt_sign * 0.16 * w, 0.0)
			_apply_rest_target(BoneSlot.SPINE2, Vector3(-0.24 * w, 0.0, 0.0), 0.70 * w)
			_apply_rest_target(BoneSlot.SPINE3, Vector3(-0.26 * w, 0.0, 0.0), 0.72 * w)
			_apply_rest_target(BoneSlot.HEAD, Vector3(-0.42 * w, _hit_alt_sign * 0.18 * w, 0.0), 0.74 * w)
		"body_crumple":
			# Doubled-over solar-plexus crumple stagger (unmistakably folded forward over gut!)
			var w: float = clampf(sin(clampf(hp, 0.0, 0.90) * PI * 0.68), 0.35, 1.0)
			out_body_pos = Vector3(0.0, -0.14 * w, -0.06 * w)
			out_body_rot = Vector3(0.22 * w, 0.0, 0.0)
			_apply_rest_target(BoneSlot.HIPS, Vector3(0.14 * w, 0.0, 0.0), 0.72 * w)
			_apply_rest_target(BoneSlot.SPINE1, Vector3(0.20 * w, 0.0, 0.0), 0.78 * w)
			_apply_rest_target(BoneSlot.SPINE2, Vector3(0.26 * w, 0.0, 0.0), 0.82 * w)
			_apply_rest_target(BoneSlot.SPINE3, Vector3(0.24 * w, 0.0, 0.0), 0.80 * w)
			_apply_rest_target(BoneSlot.HEAD, Vector3(0.38 * w, 0.0, 0.0), 0.78 * w)
			_apply_rest_target(BoneSlot.UARM_R, Vector3(0.0, 1.05, 0.74), 0.76 * w)
			_apply_rest_target(BoneSlot.FARM_R, Vector3(0.0, 1.56, 0.0), 0.78 * w)
			_apply_rest_target(BoneSlot.UARM_L, Vector3(0.0, -1.05, -0.74), 0.76 * w)
			_apply_rest_target(BoneSlot.FARM_L, Vector3(0.0, -1.56, 0.0), 0.78 * w)
			_apply_rest_target(BoneSlot.THIGH_L, Vector3(-0.56, 0.0, 0.14), 0.68 * w)
			_apply_rest_target(BoneSlot.SHIN_L, Vector3(1.06, 0.0, 0.0), 0.68 * w)
			_apply_rest_target(BoneSlot.THIGH_R, Vector3(-0.46, 0.0, -0.14), 0.68 * w)
			_apply_rest_target(BoneSlot.SHIN_R, Vector3(0.92, 0.0, 0.0), 0.68 * w)
		"kneel":
			# UNMISTAKABLE GUT-CLUTCHING KNEELING STAGGER (NEVER standing/Idle!):
			# Drops center of gravity -0.34m onto a buckled knee, torso hunched forward clutching stomach, head dropped!
			var k_in: float = clampf(hp / 0.20, 0.0, 1.0)
			var k_w: float = lerpf(0.65, 1.0, k_in * k_in * (3.0 - 2.0 * k_in))
			out_body_pos = Vector3(0.0, -0.34 * k_w, -0.06 * k_w)
			out_body_rot = Vector3(0.14 * k_w, 0.0, 0.0)
			_apply_rest_target(BoneSlot.HIPS, Vector3(0.16 * k_w, 0.0, 0.0), 0.84 * k_w)
			_apply_rest_target(BoneSlot.SPINE1, Vector3(0.22 * k_w, 0.0, 0.0), 0.86 * k_w)
			_apply_rest_target(BoneSlot.SPINE2, Vector3(0.28 * k_w, 0.0, 0.0), 0.90 * k_w)
			_apply_rest_target(BoneSlot.SPINE3, Vector3(0.26 * k_w, 0.0, 0.0), 0.90 * k_w)
			_apply_rest_target(BoneSlot.HEAD, Vector3(0.46 * k_w, 0.0, 0.0), 0.88 * k_w)
			# Both arms folded tightly clutching ribs/stomach!
			_apply_rest_target(BoneSlot.UARM_R, Vector3(0.0, 0.96, 0.76), 0.90 * k_w)
			_apply_rest_target(BoneSlot.FARM_R, Vector3(0.0, 1.62, 0.0), 0.90 * k_w)
			_apply_rest_target(BoneSlot.UARM_L, Vector3(0.0, -0.96, -0.76), 0.90 * k_w)
			_apply_rest_target(BoneSlot.FARM_L, Vector3(0.0, -1.62, 0.0), 0.90 * k_w)
			# Asymmetrical buckled kneel: left foot planted deep forward, right knee dropped down toward floor!
			_apply_rest_target(BoneSlot.THIGH_L, Vector3(-1.18, 0.0, 0.16), 0.92 * k_w)
			_apply_rest_target(BoneSlot.SHIN_L, Vector3(1.56, 0.0, 0.0), 0.92 * k_w)
			_apply_rest_target(BoneSlot.THIGH_R, Vector3(0.26, 0.0, -0.16), 0.92 * k_w)
			_apply_rest_target(BoneSlot.SHIN_R, Vector3(1.86, 0.0, 0.0), 0.92 * k_w)
		"launch", "otg_lift":
			# UNMISTAKABLE UPWARD-LAUNCHED ARCHED-BACK AIRBORNE SILHOUETTE (~42 deg sky-arch — NEVER flat horizontal like knockback!)
			out_body_pos = Vector3(0.0, 0.06, 0.0)
			out_body_rot = Vector3(-0.26, 0.0, 0.0)
			_apply_rest_target(BoneSlot.HIPS, Vector3(-0.14, 0.0, 0.0), 0.78)
			_apply_rest_target(BoneSlot.SPINE1, Vector3(-0.16, 0.0, 0.0), 0.82)
			_apply_rest_target(BoneSlot.SPINE2, Vector3(-0.22, 0.0, 0.0), 0.86)
			_apply_rest_target(BoneSlot.SPINE3, Vector3(-0.22, 0.0, 0.0), 0.86)
			_apply_rest_target(BoneSlot.HEAD, Vector3(-0.36, 0.0, 0.0), 0.84)
			# Arms flung wide open & upward like a classic fighting-game pop-up launcher!
			_apply_rest_target(BoneSlot.UARM_R, Vector3(0.0, -0.20, -0.78), 0.88)
			_apply_rest_target(BoneSlot.FARM_R, Vector3(0.0, 0.36, 0.0), 0.82)
			_apply_rest_target(BoneSlot.UARM_L, Vector3(0.0, 0.20, 0.78), 0.88)
			_apply_rest_target(BoneSlot.FARM_L, Vector3(0.0, -0.36, 0.0), 0.82)
			# Legs dangling asymmetrically below rising torso!
			_apply_rest_target(BoneSlot.THIGH_L, Vector3(-0.34, 0.0, 0.18), 0.84)
			_apply_rest_target(BoneSlot.SHIN_L, Vector3(0.76, 0.0, 0.0), 0.82)
			_apply_rest_target(BoneSlot.THIGH_R, Vector3(-0.10, 0.0, -0.18), 0.84)
			_apply_rest_target(BoneSlot.SHIN_R, Vector3(0.46, 0.0, 0.0), 0.82)
		"air_hit":
			# UNMISTAKABLE MIDAIR JUGGLE CURL + IMPACT RECOIL PULSE (tight tucked knees & curled torso — night-and-day vs open arched launch!)
			var pulse: float = sin(clampf(hp / 0.55, 0.0, 1.0) * PI)
			out_body_pos = Vector3(0.0, 0.04, -0.06 * pulse)
			out_body_rot = Vector3(0.26 - 0.18 * pulse, _hit_alt_sign * 0.26 * pulse, _hit_alt_sign * 0.16 * pulse)
			out_body_scale = Vector3(1.0 + 0.08 * pulse, 1.0 - 0.06 * pulse, 1.0)
			_apply_rest_target(BoneSlot.HIPS, Vector3(0.18, 0.0, 0.0), 0.84)
			_apply_rest_target(BoneSlot.SPINE1, Vector3(0.20, 0.0, 0.0), 0.86)
			_apply_rest_target(BoneSlot.SPINE2, Vector3(0.24, _hit_alt_sign * 0.20 * pulse, 0.0), 0.88)
			_apply_rest_target(BoneSlot.SPINE3, Vector3(0.22, _hit_alt_sign * 0.22 * pulse, 0.0), 0.88)
			_apply_rest_target(BoneSlot.HEAD, Vector3(0.20 - 0.56 * pulse, _hit_alt_sign * 0.28 * pulse, 0.0), 0.90)
			# Arms curled defensively near chest/face!
			_apply_rest_target(BoneSlot.UARM_R, Vector3(-0.34, 1.12, 0.28), 0.88)
			_apply_rest_target(BoneSlot.FARM_R, Vector3(0.0, 1.66, 0.0), 0.88)
			_apply_rest_target(BoneSlot.UARM_L, Vector3(-0.34, -1.12, -0.28), 0.88)
			_apply_rest_target(BoneSlot.FARM_L, Vector3(0.0, -1.66, 0.0), 0.88)
			# Both knees tucked tightly up under chest (compact airborne juggle ball!)
			_apply_rest_target(BoneSlot.THIGH_L, Vector3(-1.14, 0.0, 0.18), 0.92)
			_apply_rest_target(BoneSlot.SHIN_L, Vector3(1.72, 0.0, 0.0), 0.92)
			_apply_rest_target(BoneSlot.THIGH_R, Vector3(-0.88, 0.0, -0.18), 0.92)
			_apply_rest_target(BoneSlot.SHIN_R, Vector3(1.48, 0.0, 0.0), 0.92)
		"ground_bounce":
			if bound_compress_ratio > 0.001:
				# STAGE 1: SMASHED FLAT HORIZONTALLY AGAINST FLOOR (violent squash pancake!)
				var sq: float = clampf(bound_compress_ratio, 0.0, 1.0)
				out_body_pos = Vector3(0.0, -0.02 * sq, 0.0)
				out_body_rot = Vector3.ZERO
				out_body_scale = Vector3(1.0 + 0.20 * sq, 1.0 - 0.22 * sq, 1.0 + 0.16 * sq)
			elif not is_on_floor:
				# STAGE 2: TUMBLING UPWARD REBOUND BOUNCE OFF FLOOR (body launched up nearly horizontal -> tumbling upward!)
				out_body_pos = Vector3(0.0, 0.04, 0.0)
				out_body_rot = Vector3(lerpf(-1.02, -0.44, hp), 0.0, 0.16 * sin(hp * PI))
				out_body_scale = Vector3(0.94, 1.08, 0.94)
				_apply_rest_target(BoneSlot.SPINE2, Vector3(-0.26, 0.0, 0.0), 0.82)
				_apply_rest_target(BoneSlot.HEAD, Vector3(-0.34, 0.0, 0.0), 0.80)
				# Limbs trailing downward beneath the rebounding torso like a bounced object!
				_apply_rest_target(BoneSlot.UARM_R, Vector3(0.0, 0.95, 0.42), 0.82)
				_apply_rest_target(BoneSlot.FARM_R, Vector3(0.0, 0.48, 0.0), 0.76)
				_apply_rest_target(BoneSlot.UARM_L, Vector3(0.0, -0.95, -0.42), 0.82)
				_apply_rest_target(BoneSlot.FARM_L, Vector3(0.0, -0.48, 0.0), 0.76)
				_apply_rest_target(BoneSlot.THIGH_L, Vector3(-0.72, 0.0, 0.18), 0.80)
				_apply_rest_target(BoneSlot.SHIN_L, Vector3(1.18, 0.0, 0.0), 0.78)
				_apply_rest_target(BoneSlot.THIGH_R, Vector3(-0.48, 0.0, -0.18), 0.80)
				_apply_rest_target(BoneSlot.SHIN_R, Vector3(0.92, 0.0, 0.0), 0.78)
		"knockback":
			# UNMISTAKABLE HORIZONTAL BLOWN-BACK AIRBORNE FLIGHT (~68 deg flat backward launch!)
			out_body_pos = Vector3(0.0, 0.04, 0.0)
			out_body_rot = Vector3(-1.18, 0.0, 0.0)
			_apply_rest_target(BoneSlot.HIPS, Vector3(-0.10, 0.0, 0.0), 0.78)
			_apply_rest_target(BoneSlot.SPINE2, Vector3(-0.16, 0.0, 0.0), 0.82)
			_apply_rest_target(BoneSlot.HEAD, Vector3(-0.34, 0.0, 0.0), 0.82)
			# Arms & legs streaming forward-outward from horizontal blast force!
			_apply_rest_target(BoneSlot.UARM_R, Vector3(0.0, 0.86, -0.28), 0.86)
			_apply_rest_target(BoneSlot.FARM_R, Vector3(0.0, 0.34, 0.0), 0.80)
			_apply_rest_target(BoneSlot.UARM_L, Vector3(0.0, -0.86, 0.28), 0.86)
			_apply_rest_target(BoneSlot.FARM_L, Vector3(0.0, -0.34, 0.0), 0.80)
			_apply_rest_target(BoneSlot.THIGH_L, Vector3(-0.16, 0.0, 0.14), 0.86)
			_apply_rest_target(BoneSlot.SHIN_L, Vector3(0.28, 0.0, 0.0), 0.84)
			_apply_rest_target(BoneSlot.THIGH_R, Vector3(-0.08, 0.0, -0.14), 0.86)
			_apply_rest_target(BoneSlot.SHIN_R, Vector3(0.22, 0.0, 0.0), 0.84)
		"wall_splat":
			# UNMISTAKABLE FLAT UPRIGHT WALL-IMPACT SPLAT (back square against -Z wall, BOTH arms splayed wide laterally ±X, head slumped!)
			out_body_pos = Vector3(0.0, -0.08 * hp, 0.0)
			out_body_rot = Vector3(0.04, 0.0, 0.0)
			_apply_rest_target(BoneSlot.HIPS, Vector3(0.04, 0.0, 0.0), 0.96)
			_apply_rest_target(BoneSlot.SPINE1, Vector3(0.04, 0.0, 0.0), 0.94)
			_apply_rest_target(BoneSlot.SPINE2, Vector3(0.06, 0.0, 0.0), 0.94)
			_apply_rest_target(BoneSlot.SPINE3, Vector3(0.06, 0.0, 0.0), 0.94)
			_apply_rest_target(BoneSlot.HEAD, Vector3(0.52, 0.0, 0.0), 0.92)
			# Wide anime X-splat arms pinned laterally (±X) flat against the wall behind torso!
			_apply_rest_target(BoneSlot.SHOULDER_R, Vector3(0.0, -0.18, -0.10), 0.90)
			_apply_rest_target(BoneSlot.UARM_R, Vector3(0.0, -0.24, -0.34), 0.96)
			_apply_rest_target(BoneSlot.FARM_R, Vector3(0.0, 0.22, 0.0), 0.92)
			_apply_rest_target(BoneSlot.SHOULDER_L, Vector3(0.0, 0.18, 0.10), 0.90)
			_apply_rest_target(BoneSlot.UARM_L, Vector3(0.0, 0.24, 0.34), 0.96)
			_apply_rest_target(BoneSlot.FARM_L, Vector3(0.0, -0.22, 0.0), 0.92)
			_apply_rest_target(BoneSlot.THIGH_L, Vector3(-0.32, 0.0, 0.26), 0.86)
			_apply_rest_target(BoneSlot.SHIN_L, Vector3(0.56, 0.0, 0.0), 0.84)
			_apply_rest_target(BoneSlot.THIGH_R, Vector3(-0.24, 0.0, -0.26), 0.86)
			_apply_rest_target(BoneSlot.SHIN_R, Vector3(0.46, 0.0, 0.0), 0.84)
		"downed", "hard_knockdown":
			# 100% FLAT SUPINE SPRAWL ON FLOOR via mixamo/Falling_Back_Death u=0.74..0.94 (hy=0.13m, rf=0.07m, lf=0.06m)!
			out_body_pos = Vector3.ZERO
			out_body_rot = Vector3.ZERO
			out_body_scale = Vector3.ONE

static func _default_hit_duration(hit_kind: String) -> float:
	match hit_kind:
		"light", "escape_tech_stand":
			return 0.24
		"low_stagger", "escape_backflip":
			return 0.36
		"air_hit":
			return 0.38
		"body_crumple":
			return 0.42
		"screw_spin":
			return 0.44
		"heavy":
			return 0.46
		"ground_bounce":
			return 0.54
		"wall_splat", "otg_lift":
			return 0.56
		"screw_slide":
			return 0.58
		"knockback":
			return 0.62
		"launch", "downed", "hard_knockdown":
			return 0.72
		"kneel":
			return 0.78
		_:
			return 0.34

static func _get_mixamo_attack_window(clip_name: String) -> PackedFloat32Array:
	return _MIXAMO_ATTACK_WINDOWS.get(clip_name, _DEFAULT_MIXAMO_ATTACK_WINDOW) as PackedFloat32Array

func _sync_mixamo_pose(
	delta: float,
	clip_name: String,
	state: int,
	attack_phase: String,
	phase_progress: float,
	attack_progress: float,
	in_hit: bool,
	hit_kind: String,
	hit_progress: float,
	anim_time: float,
	move_speed_ratio: float,
	is_on_floor: bool = true
) -> void:
	if _anim_player == null or not is_instance_valid(_anim_player) or clip_name == "":
		return
	var anim: Animation = _anim_player.get_animation(clip_name)
	if anim == null or anim.length <= 0.01:
		return
	var hp: float = clampf(hit_progress, 0.0, 1.0)
	var u: float = 0.0
	var safe_dt: float = maxf(delta, 0.0)
	var flat_spd: float = maxf(move_speed_ratio, 0.0) * 4.65
	if state == 4 and not in_hit:
		var mw: PackedFloat32Array = _get_mixamo_attack_window(clip_name)
		var is_duck_hook: bool = (_last_attack_style.to_lower() == "bal_duck_hook" and clip_name == "mixamo/Hook_Punch")
		var pp: float = clampf(phase_progress, 0.0, 1.0)
		u = clampf(attack_progress, 0.0, 1.0)
		if attack_phase == "windup":
			# Anticipation coil build: smooth ease-in-out so shoulder twist / knee chamber reads crisply
			var w_ease: float = lerpf(pp, pp * pp * (3.0 - 2.0 * pp), 0.38)
			u = lerpf(0.04, 0.14, w_ease) if is_duck_hook else lerpf(mw[0], mw[1], w_ease)
			out_contact_fit = 0.34 * w_ease
			out_contact_fit_max = 0.28
		elif attack_phase == "active":
			# Crisp strike acceleration into brief apex readability plateau (0.55..0.85), then seamless handoff to recovery
			var a_ease: float = 0.0
			if pp < 0.55:
				var p0: float = pp / 0.55
				a_ease = 0.72 * (1.0 - pow(1.0 - p0, 1.6))
			elif pp < 0.85:
				a_ease = lerpf(0.72, 0.88, (pp - 0.55) / 0.30)
			else:
				a_ease = lerpf(0.88, 1.0, (pp - 0.85) / 0.15)
			u = lerpf(0.44, 0.55, a_ease) if is_duck_hook else lerpf(mw[2], mw[3], a_ease)
			out_contact_fit = 0.94
			out_contact_fit_max = 0.52
		elif attack_phase == "recovery":
			var rec_u: float = _recovery_snap_u(pp, 0.14)
			var is_grounded_dash_atk: bool = (is_on_floor and (_last_attack_id == "d_c" or _last_attack_id == "dash_c" or _last_attack_id == "d_x" or _last_attack_id == "dash_x"))
			if is_duck_hook:
				u = lerpf(0.55, 0.72, rec_u)
			elif is_grounded_dash_atk and clip_name == "mixamo/Flying_Kick":
				# Grounded Agile DC brake-plant: rapid touchdown on right plant foot (u=0.45) -> both feet planted (u=0.59, <=1.50x)!
				u = lerpf(0.35, 0.59, rec_u)
			elif is_grounded_dash_atk and clip_name == "mixamo_capoeira/chapa_2":
				# Grounded Agile DX brake-plant: kicking leg drops solidly to floor (u=0.56..0.88, <=1.48x)!
				u = lerpf(0.56, 0.88, rec_u)
			elif is_grounded_dash_atk and clip_name == "mixamo/Roundhouse_Kick":
				# Grounded Balanced DX brake-plant: both feet plant firmly into brake stance (u=0.56..0.76, <=1.47x)!
				u = lerpf(0.56, 0.76, rec_u)
			else:
				u = lerpf(mw[3], mw[4], rec_u)
	elif state == 8 and clip_name == "mixamo/Center_Block":
		u = 0.72 + 0.035 * sin(anim_time * 3.2)
	elif in_hit or state == 10:
		# Read-only semantic telemetry (0% procedural bone override / zero colliding kneel IK on Mixamo clips!)
		if hit_kind == "body_crumple":
			_tgt_spine.x = 0.62
		# 5-HitState silhouette-differentiated windows + dynamic <= 1.55x speed cap!
		var h_u0: float = 0.0
		var h_u1: float = 1.0
		var h_curve: float = hp
		var h_loop: bool = false
		var skip_speed_cap: bool = false
		var is_launch_kind: bool = (hit_kind == "launch" or hit_kind == "otg_lift")
		var is_downed_kind: bool = (hit_kind == "downed" or hit_kind == "hard_knockdown" or state == 10)
		if hit_kind == "ground_bounce":
			if bound_compress_ratio > 0.001:
				# Stage 1: Smashed flat horizontally against floor (Falling_Back_Death u=0.74..0.88: hy=0.13m, rf=0.07m, lf=0.06m!)
				h_u0 = 0.74
				h_u1 = 0.88
				h_curve = 1.0 - clampf(bound_compress_ratio, 0.0, 1.0)
				skip_speed_cap = true
			elif is_on_floor:
				# Floor safety guard: full flat supine sprawl!
				h_u0 = 0.74
				h_u1 = 0.94
			elif clip_name == "mixamo/Sweep_Fall":
				# Stage 2: Tumbling upward rebound ascent off floor (hy=0.82m, legs trailing upward!)
				h_u0 = 0.36
				h_u1 = 0.50
			elif clip_name == "mixamo/Flying_Back_Death":
				# Airborne rebound fallback (strictly BEFORE u=0.30 floor collapse!)
				h_u0 = 0.09
				h_u1 = 0.20
			elif clip_name == "mixamo/Falling_Back_Death":
				h_u0 = 0.74
				h_u1 = 0.92
			else:
				h_u0 = 0.14
				h_u1 = 0.40
		elif is_launch_kind and clip_name == "mixamo/Flying_Back_Death":
			# AIRBORNE_LAUNCH rising arched-back pose (u=0.06..0.14 stays cleanly sky-arched ~42 deg, NEVER horizontal!)
			h_u0 = 0.06
			h_u1 = 0.14
		elif is_launch_kind and clip_name == "mixamo/Sweep_Fall":
			h_u0 = 0.34
			h_u1 = 0.46
		elif hit_kind == "air_hit" and clip_name == "mixamo/Hit_To_Body":
			# Midair juggle recoil pulse base (tight curl applied in silhouette overlay!)
			h_u0 = 0.10
			h_u1 = 0.38
		elif hit_kind == "air_hit" and clip_name == "mixamo/Stomach_Hit":
			h_u0 = 0.08
			h_u1 = 0.36
		elif hit_kind == "knockback" and clip_name == "mixamo/Flying_Back_Death":
			# Horizontal blown-back airborne flight (u=0.10..0.21 strictly BEFORE u=0.30 floor drop!)
			h_u0 = 0.10
			h_u1 = 0.21
		elif is_downed_kind and clip_name == "mixamo/Falling_Back_Death":
			# DOWNED & HARD_KNOCKDOWN 100% flat supine sprawl from frame 1 (u=0.74..0.94: hy=0.13m, rf=0.07m, lf=0.06m!)
			h_u0 = 0.74
			h_u1 = 0.94
		elif hit_kind == "kneel" and clip_name == "mixamo/Stomach_Hit":
			h_u0 = 0.12
			h_u1 = 0.44
		elif hit_kind == "kneel" and clip_name == "mixamo/Kidney_Hit":
			h_u0 = 0.18
			h_u1 = 0.50
		elif hit_kind == "kneel" and clip_name == "mixamo/Standing_React_Large_From_Front":
			h_u0 = 0.08
			h_u1 = 0.46
		elif hit_kind == "kneel" and clip_name == "mixamo_action_adventure/falling_to_roll":
			h_u0 = 0.61
			h_u1 = 0.78
			h_curve = pow(hp, 0.55)
		elif hit_kind == "body_crumple" and clip_name == "mixamo/Kidney_Hit":
			h_u0 = 0.20
			h_u1 = 0.60
			h_curve = pow(hp, 0.78)
		elif hit_kind == "body_crumple" and clip_name == "mixamo/Hit_To_Body":
			h_u0 = 0.12
			h_u1 = 0.44
		elif hit_kind == "escape_backflip" and (clip_name == "mixamo_capoeira/macaco_side" or clip_name == "mixamo_capoeira/au"):
			h_u0 = 0.28
			h_u1 = 0.74
		elif hit_kind == "escape_tech_stand":
			if clip_name == "mixamo/Kip_Up":
				h_u0 = 0.22
				h_u1 = 0.86
			elif clip_name == "mixamo_action_adventure/falling_to_roll":
				h_u0 = 0.62
				h_u1 = 0.94
			elif clip_name == "mixamo_action_adventure/cover_to_stand":
				h_u0 = 0.18
				h_u1 = 0.72
			else:
				h_u0 = 0.56
				h_u1 = 0.90
		elif hit_kind == "screw_spin":
			if clip_name == "mixamo_capoeira/au_to_role":
				h_u0 = 0.16
				h_u1 = 0.54
			elif clip_name == "mixamo_capoeira/chapa_giratoria_2":
				h_u0 = 0.32
				h_u1 = 0.72
			else:
				h_loop = true
				u = fposmod(0.10 + hp * 0.85, 1.0)
		elif clip_name == "mixamo/Sweep_Fall":
			h_u0 = 0.36
			h_u1 = 0.50
		elif clip_name == "mixamo/Flying_Back_Death":
			# Airborne launch / knockback arc strictly before u=0.30 floor drop!
			h_u0 = 0.08
			h_u1 = 0.20
		elif clip_name == "mixamo/Falling_Back_Death":
			h_u0 = 0.74
			h_u1 = 0.94
		elif clip_name == "mixamo/Receive_Uppercut_To_The_Face":
			h_u0 = 0.06
			h_u1 = 0.44
		elif clip_name == "mixamo/Standing_React_Large_From_Front":
			h_u0 = 0.08
			h_u1 = 0.48
		elif clip_name == "mixamo/Kidney_Hit":
			h_u0 = 0.20
			h_u1 = 0.60
		elif hit_kind == "wall_splat":
			h_u0 = 0.22
			h_u1 = 0.58
		elif hit_kind == "knockback" and clip_name == "mixamo/Knocked_Down":
			h_u0 = 0.14
			h_u1 = 0.46
		elif clip_name == "mixamo_action_adventure/falling_idle":
			h_loop = true
			u = fposmod(0.12 + hp * 0.82, 1.0)
		elif clip_name == "mixamo/Getting_Up":
			h_u0 = 0.68
			h_u1 = 0.84
		elif clip_name == "mixamo/Kip_Up":
			# Natural-speed combat wakeup: u=0.22..0.86 (1.30s span over 0.85s = 1.53x <= 1.60x!)
			h_u0 = 0.22
			h_u1 = 0.86
		elif clip_name == "mixamo/Knocked_Down":
			h_u0 = 0.50
			h_u1 = 0.84
		elif clip_name == "mixamo/Head_Hit":
			# Crisp head whip-back core (peak at u=0.20, 0.344s over 0.24s = 1.43x <= 1.58x!)
			h_u0 = 0.04
			h_u1 = 0.28
		elif clip_name == "mixamo/Hit_To_Body":
			h_u0 = 0.12
			h_u1 = 0.44
		elif clip_name == "mixamo/Stomach_Hit":
			h_u0 = 0.06
			h_u1 = 0.34
		else:
			h_u0 = 0.04
			h_u1 = 0.42
		if not h_loop:
			if not skip_speed_cap:
				var eff_hit_dur: float = hit_duration if hit_duration > 0.05 else _default_hit_duration(hit_kind)
				if clip_name == "mixamo/Kip_Up" and state == 10:
					eff_hit_dur = 0.85
				elif is_downed_kind and state == 10:
					eff_hit_dur = 0.72
				var max_u_span: float = (eff_hit_dur * 1.55) / maxf(anim.length, 0.1)
				h_u1 = minf(h_u1, h_u0 + max_u_span)
			u = lerpf(h_u0, h_u1, h_curve)
	elif state == 14:
		if clip_name == "mixamo/Kip_Up":
			u = lerpf(0.22, 0.88, hp if hp > 0.001 else clampf(_mixamo_clip_elapsed / 0.85, 0.0, 1.0))
		elif clip_name == "mixamo_action_adventure/falling_to_roll":
			# u=0.18..0.86 keeps the head-tucked shoulder roll (0.25..0.55); 0.42+ only showed sitting up while sliding
			u = lerpf(0.18, 0.86, hp if hp > 0.001 else clampf(_mixamo_clip_elapsed / 0.45, 0.0, 1.0))
		elif clip_name == "mixamo/Getting_Up":
			u = lerpf(0.68, 0.88, hp if hp > 0.001 else clampf(_mixamo_clip_elapsed / 0.85, 0.0, 1.0))
		else:
			u = hp
	elif clip_name == "mixamo/Fighting_Idle":
		u = fposmod(anim_time / maxf(anim.length, 0.1), 1.0)
		out_body_pos.y = 0.024
	elif clip_name == "mixamo/Bouncing_Fight_Idle":
		u = fposmod((anim_time * 0.88) / maxf(anim.length, 0.1), 1.0)
	elif (state == 5 or state == 2) and not is_on_floor and clip_name == "mixamo/Flying_Kick":
		# Sleek forward-leaning aerial chase-dash rush pose (u=0.06..0.17 over 0.20s — replaces helpless falling_idle!)
		var cd_t: float = clampf(_mixamo_clip_elapsed / 0.20, 0.0, 1.0)
		u = lerpf(0.06, 0.17, 1.0 - pow(1.0 - cd_t, 1.45))
		out_body_rot.x = 0.22
	elif clip_name == "mixamo/Dodging_Back":
		var db_t: float = clampf(_mixamo_clip_elapsed / 0.45, 0.0, 1.0)
		u = clampf(0.10 + (1.0 - pow(1.0 - db_t, 1.45)) * 0.72, 0.10, 0.86)
	elif clip_name.begins_with("mixamo_overhaul/"):
		match clip_name:
			"mixamo_overhaul/fast_run":
				# Agile Run & Balanced Dash (0.533s, measured natural stride ~4.25 m/s) — continuous phase across gait switches!
				var fr_spd: float = clampf(flat_spd / 4.25, 0.75, 1.55)
				if _loco_clip != clip_name:
					if not _is_locomotion_cycle_clip(_loco_clip):
						_loco_phase = 0.0
					_loco_clip = clip_name
				_loco_phase = fposmod(_loco_phase + (safe_dt * fr_spd) / maxf(anim.length, 0.1), 1.0)
				u = _loco_phase
			"mixamo_overhaul/heavy_jog":
				# Heavy Slow Run (0.733s, measured natural stance stride ~2.25 m/s) — continuous phase across gait switches!
				var hj_spd: float = clampf(flat_spd / 2.25, 0.75, 1.76)
				if _loco_clip != clip_name:
					if not _is_locomotion_cycle_clip(_loco_clip):
						_loco_phase = 0.0
					_loco_clip = clip_name
				_loco_phase = fposmod(_loco_phase + (safe_dt * hj_spd) / maxf(anim.length, 0.1), 1.0)
				u = _loco_phase
			"mixamo_overhaul/soft_landing":
				# Grounded knee-absorption cushion window u=0.20..0.36 (0.336s over 0.22s = 1.53x, dips to hy=0.63m then rebounds!)
				var sl_t: float = clampf(_mixamo_clip_elapsed / 0.22, 0.0, 1.0)
				u = lerpf(0.20, 0.36, 1.0 - pow(1.0 - sl_t, 1.35))
			_:
				u = fposmod(anim_time / maxf(anim.length, 0.1), 1.0)
	elif clip_name.begins_with("mixamo_action_adventure/"):
		match clip_name:
			"mixamo_action_adventure/idle", "mixamo_action_adventure/idle_2", "mixamo_action_adventure/idle_3":
				u = fposmod(anim_time / maxf(anim.length, 0.1), 1.0)
			"mixamo_action_adventure/walking":
				# Stride-synced walk speed (measured natural stride ~1.50 m/s) — continuous phase across Walk<->Run<->Dash!
				var walk_spd: float = clampf(flat_spd / 1.50, 0.75, 1.45)
				if _loco_clip != clip_name:
					if not _is_locomotion_cycle_clip(_loco_clip):
						_loco_phase = 0.0
					_loco_clip = clip_name
				_loco_phase = fposmod(_loco_phase + (safe_dt * walk_spd) / maxf(anim.length, 0.1), 1.0)
				u = _loco_phase
			"mixamo_action_adventure/running":
				# Stride-synced Balanced Run & Heavy Dash (measured natural stride ~3.35 m/s) — continuous phase!
				var run_spd: float = clampf(flat_spd / 3.35, 0.75, 1.65)
				if _loco_clip != clip_name:
					if not _is_locomotion_cycle_clip(_loco_clip):
						_loco_phase = 0.0
					_loco_clip = clip_name
				_loco_phase = fposmod(_loco_phase + (safe_dt * run_spd) / maxf(anim.length, 0.1), 1.0)
				u = _loco_phase
			"mixamo_action_adventure/falling_idle":
				u = fposmod((anim_time * 0.95) / maxf(anim.length, 0.1), 1.0)
			"mixamo_action_adventure/jumping_up":
				# Native 0.233s clip played over 0.26s (~0.90x near-native takeoff speed!)
				var jt: float = clampf(_mixamo_clip_elapsed / 0.26, 0.0, 1.0)
				u = clampf(1.0 - pow(1.0 - jt, 1.30), 0.0, 0.99)
			"mixamo_action_adventure/run_to_stop":
				# Crisp 0.18s..0.32s brake deceleration window (u=0.18..0.52 = 0.29s span -> ~1.5x at 0.18s)
				var rts_t: float = clampf(_mixamo_clip_elapsed / 0.24, 0.0, 1.0)
				u = clampf(0.18 + (1.0 - pow(1.0 - rts_t, 1.40)) * 0.36, 0.18, 0.56)
			"mixamo_action_adventure/hard_landing":
				var hl_t: float = clampf(_mixamo_clip_elapsed / 0.24, 0.0, 1.0)
				u = clampf(0.10 + (1.0 - pow(1.0 - hl_t, 1.40)) * 0.20, 0.10, 0.34)
			"mixamo_action_adventure/falling_to_roll":
				var ftr_t: float = clampf(_mixamo_clip_elapsed / 0.52, 0.0, 1.0)
				u = clampf(0.42 + (1.0 - pow(1.0 - ftr_t, 1.30)) * 0.50, 0.42, 0.94)
			_:
				u = fposmod(anim_time / maxf(anim.length, 0.1), 1.0)
	elif clip_name == "mixamo/Getting_Up":
		u = lerpf(0.68, 0.88, hp)
	elif clip_name == "mixamo/Kip_Up":
		u = lerpf(0.22, 0.88, hp)
	elif clip_name == "mixamo/Knocked_Down":
		u = lerpf(0.50, 0.84, hp)
	elif clip_name == "mixamo/Falling_Back_Death":
		u = lerpf(0.64, 0.92, hp)
	else:
		u = clampf(attack_progress, 0.0, 1.0)
	var seek_t: float = clampf(u, 0.0, 0.999) * anim.length
	_anim_player.seek(seek_t, true)
	_anim_player.advance(0.0)
	if direct_track_assembler != null and not _anim_player.is_inside_tree() and direct_track_assembler.has_method("apply_animation_tracks_direct"):
		direct_track_assembler.call("apply_animation_tracks_direct", anim, seek_t)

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
		var w_e: float = lerpf(pp, pp * pp, 0.55)
		u = lerpf(tw.x, tw.y, w_e)
	elif attack_phase == "active":
		var hit_snap: float = 1.0 - pow(1.0 - pp, 1.85)
		u = lerpf(tw.y + 0.02, tw.z, hit_snap)
	elif attack_phase == "recovery":
		var snap_u: float = _recovery_snap_u(pp, 0.14)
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

	var in_hit: bool = (hit_kind != "" and state != 4)
	var low_eval_style: String = motion_style.to_lower()
	var allow_mixamo_eval: bool = true
	if state == 4 and not in_hit:
		allow_mixamo_eval = is_mixamo_style(low_eval_style) or (body_morph_profile != "" and low_eval_style == "roundhouse_kick")
	elif state == 11 and not in_hit:
		allow_mixamo_eval = false
	elif state == 8 and low_eval_style == "guard_counter":
		allow_mixamo_eval = false
	var mixamo_clip: String = _get_active_mixamo_clip() if allow_mixamo_eval else ""
	var prev_eval_state: int = _last_eval_state
	var leaving_mixamo: bool = false
	if not allow_mixamo_eval and _anim_player != null and is_instance_valid(_anim_player) and is_mixamo_clip_name(str(_anim_player.current_animation)):
		_anim_player.stop()
		leaving_mixamo = true
	if mixamo_clip != "":
		# Real Mixamo mocap playback with 54-bone Hybrid Dead-Blending Inertialization (C1 velocity-continuous!)
		var entered_new_clip: bool = (mixamo_clip != _last_mixamo_clip or not last_used_mixamo_clip)
		var move_id_changed: bool = (state == 4 and not in_hit and active_move_id != "" and active_move_id != _last_move_id_eval)
		var phase_restarted: bool = (state == 4 and not in_hit and _last_phase != "" and _last_phase != "windup" and attack_phase == "windup")
		var state_attack_restarted: bool = (state == 4 and not in_hit and (_last_attack_id != attack_id or _last_attack_style != motion_style or move_id_changed or phase_restarted))
		var same_clip_attack_restart: bool = (state_attack_restarted and mixamo_clip == _last_mixamo_clip and last_used_mixamo_clip)
		var state_changed: bool = (prev_eval_state >= 0 and prev_eval_state != state)
		var hit_retriggered: bool = (in_hit and _hit_snap_pending)
		if hit_retriggered:
			_hit_snap_pending = false
		var hit_changed: bool = (in_hit and (hit_kind != _last_hit_kind_eval or hit_retriggered))
		var duck_phase_snap: bool = (state == 4 and not in_hit and low_eval_style == "bal_duck_hook" and _last_phase == "windup" and attack_phase == "active")
		var is_dash_atk_id: bool = (attack_id == "d_c" or attack_id == "dash_c" or attack_id == "d_x" or attack_id == "dash_x")
		var dash_brake_snap: bool = (state == 4 and not in_hit and is_on_floor and is_dash_atk_id and _last_phase == "active" and attack_phase == "recovery" and (mixamo_clip == "mixamo/Flying_Kick" or mixamo_clip == "mixamo_capoeira/chapa_2" or mixamo_clip == "mixamo/Roundhouse_Kick" or mixamo_clip == "mixamo/Drop_Kick" or mixamo_clip == "ext/m2m_kick_breach"))
		var need_inert: bool = (entered_new_clip or state_attack_restarted or state_changed or hit_changed or duck_phase_snap or dash_brake_snap)
		var inert_mode: int = 5 if same_clip_attack_restart else _pick_inert_mode(prev_eval_state, state, in_hit, hit_kind)
		if mixamo_clip != _last_mixamo_clip or state_attack_restarted or hit_retriggered:
			_last_mixamo_clip = mixamo_clip
			_mixamo_clip_elapsed = 0.0
			if not _is_locomotion_cycle_clip(mixamo_clip):
				_loco_clip = ""
			if _anim_player != null and is_instance_valid(_anim_player) and _anim_player.has_animation(mixamo_clip):
				_anim_player.play(mixamo_clip, 0.0, 0.001)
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
			_last_move_id_eval = active_move_id
		out_instant_snap = false
		out_blend_speed = 20.0 if (state == 4 or in_hit) else 14.0
		if stance_profile == "lol_lux":
			out_body_scale *= Vector3(0.92, 0.97, 0.94)
		_sync_mixamo_pose(
			delta,
			mixamo_clip,
			state,
			attack_phase,
			phase_progress,
			attack_progress,
			in_hit,
			hit_kind,
			hit_progress,
			anim_time,
			move_speed_ratio,
			is_on_floor
		)
		if state == 4 and not in_hit:
			_apply_clip_yaw_continuity(mixamo_clip)
			if low_eval_style == "heavy_hand_clap":
				_apply_heavy_hand_clap_overlay(attack_phase, phase_progress)
			elif low_eval_style == "bal_duck_hook":
				_apply_bal_duck_hook_overlay(attack_phase, phase_progress)
			elif low_eval_style == "bal_heel_drop_bounce":
				_apply_bal_heel_drop_overlay(attack_phase, phase_progress)
			elif low_eval_style == "bal_dive_axe_slam":
				_apply_bal_dive_axe_overlay(attack_phase, phase_progress)
			elif low_eval_style == "bal_overhead_smash":
				_apply_bal_overhead_smash_overlay(attack_phase, phase_progress)
			elif low_eval_style == "heavy_two_hand_overhead":
				_apply_heavy_two_hand_overhead_overlay(attack_phase, phase_progress)
			elif low_eval_style == "heavy_ground_pound" or low_eval_style == "mocap_m2m_ground_pound":
				_apply_heavy_ground_pound_overlay(attack_phase, phase_progress)
			elif low_eval_style == "heavy_breach_charge":
				_apply_heavy_breach_charge_overlay(attack_phase, phase_progress)
			elif low_eval_style == "heavy_quake_burst":
				_apply_heavy_quake_burst_overlay(attack_phase, phase_progress)
			elif low_eval_style == "agile_air_uppercut":
				_apply_agile_air_uppercut_overlay(attack_phase, phase_progress)
			elif low_eval_style == "agile_air_kick_1" or low_eval_style == "agile_air_front_kick":
				_apply_agile_air_tuck_overlay(false, attack_phase, phase_progress)
			elif low_eval_style == "agile_air_kick_2" or low_eval_style == "agile_air_kick_3":
				_apply_agile_air_tuck_overlay(true, attack_phase, phase_progress)
			elif low_eval_style == "agile_air_axe_drop":
				_apply_agile_air_axe_overlay(attack_phase, phase_progress)
			elif low_eval_style == "agile_rising_kick_launch":
				_apply_agile_rising_launch_overlay(attack_phase, phase_progress, 0.18)
			elif low_eval_style == "agile_rising_snap_kick" or low_eval_style == "agile_dash_upper_launch":
				_apply_agile_rising_launch_overlay(attack_phase, phase_progress, 0.14)
			elif low_eval_style == "agile_sand_kick":
				_apply_agile_sand_kick_overlay(attack_phase, phase_progress)
			if is_on_floor and is_dash_atk_id and attack_phase == "recovery":
				_apply_dash_brake_grounding(phase_progress)
		elif in_hit or state == 10:
			_apply_hit_state_silhouette_overlay(hit_kind, state, mixamo_clip, hit_progress, is_on_floor, hit_intensity)
		if need_inert:
			_capture_inertialization_offsets(inert_mode)
		_apply_pose_xfade(delta, state == 4 or in_hit, state == 4 and not in_hit and attack_phase == "active")
		_record_prev_frame_pose(delta)
		_last_eval_state = state
		_last_hit_kind_eval = hit_kind if in_hit else ""
		return
	var transitioned_from_mixamo: bool = last_used_mixamo_clip or leaving_mixamo
	var proc_inert_needed: bool = transitioned_from_mixamo or (prev_eval_state >= 0 and prev_eval_state != state)
	var proc_inert_mode: int = _pick_inert_mode(prev_eval_state, state, in_hit, hit_kind)
	last_used_mixamo_clip = false
	_last_mixamo_clip = ""
	_mixamo_clip_elapsed = 0.0
	_loco_clip = ""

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
		var mocap_need_inert: bool = proc_inert_needed or _last_attack_id != attack_id or (active_move_id != "" and active_move_id != _last_move_id_eval)
		if _was_active_spin:
			out_wrap_yaw_on_entry = true
			_was_active_spin = false
		_last_attack_id = attack_id
		_last_attack_style = motion_style
		_last_phase = attack_phase
		_last_move_id_eval = active_move_id
		_sync_mocap_attack_phase(mocap_clip, attack_phase, phase_progress, attack_progress)
		if mocap_need_inert:
			_capture_inertialization_offsets(proc_inert_mode)
		var pp_m: float = clampf(phase_progress, 0.0, 1.0)
		if attack_phase == "windup":
			out_body_pos = Vector3(0.0, 0.0, lerpf(-0.04, -0.14, pp_m))
			out_body_rot = Vector3(lerpf(-0.04, -0.12, pp_m), lerpf(-0.14, -0.34, pp_m), 0.0)
			out_body_scale = Vector3(1.05, 0.96, 1.05)
			out_blend_speed = 18.0
		elif attack_phase == "active":
			var apex_hold: float = 1.0 - pow(1.0 - pp_m, 1.85)
			out_body_pos = Vector3(0.0, 0.0, lerpf(0.06, 0.24, apex_hold))
			out_body_rot = Vector3(0.12, lerpf(-0.14, 0.24, apex_hold), 0.0)
			out_body_scale = Vector3(0.96, 1.03, 1.10)
			out_blend_speed = 24.0
			out_instant_snap = false
		elif attack_phase == "recovery":
			var rec_u: float = _recovery_snap_u(pp_m, 0.14)
			if stance_profile == "op_shanks":
				# Regal Shanks follow-through & hip-sheathe composure before returning to ready pose
				out_body_pos = Vector3(0.0, 0.0, lerpf(0.20, 0.0, rec_u))
				out_body_rot = Vector3(lerpf(0.08, 0.0, rec_u), lerpf(-0.22, 0.0, rec_u), lerpf(-0.05, 0.0, rec_u))
			else:
				out_body_pos = Vector3(0.0, 0.0, lerpf(0.20, 0.0, rec_u))
				out_body_rot = Vector3(lerpf(0.10, 0.0, rec_u), lerpf(0.20, 0.0, rec_u), 0.0)
			out_blend_speed = 16.0 if rec_u > 0.01 else 14.0
		else:
			out_blend_speed = 16.0
		_apply_pose_xfade(delta, true, attack_phase == "active")
		_record_prev_frame_pose(delta)
		_last_eval_state = state
		_last_hit_kind_eval = ""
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

	# Smoothly advance internal procedural bone states (capped blend speed + 54-bone SLERP crossfade)
	if stance_profile == "lol_lux":
		out_body_scale *= Vector3(0.92, 0.97, 0.94)
	if not in_hit and mocap_clip != "":
		if proc_inert_needed:
			_capture_inertialization_offsets(proc_inert_mode)
		_apply_pose_xfade(delta, state == 4 or in_hit)
		_record_prev_frame_pose(delta)
		_last_eval_state = state
		_last_hit_kind_eval = ""
		return
	if transitioned_from_mixamo and _skeleton != null:
		# Reset non-driven auxiliary bones (e.g. fingers) as target baseline ONLY; Inertialization springs smoothly from last pose (zero T-pose flash!)
		_skeleton.reset_bone_poses()
	var safe_blend_spd: float = clampf(out_blend_speed, 10.0, 26.0)
	var bone_blend: float = 0.48 if out_instant_snap else clampf(delta * safe_blend_spd, 0.0, 0.65)
	_step_bone_state(bone_blend)
	_apply_bones_to_skeleton()
	if proc_inert_needed or (state == 4 and not in_hit and active_move_id != "" and active_move_id != _last_move_id_eval):
		_capture_inertialization_offsets(proc_inert_mode)
	if state == 4 and not in_hit:
		_last_move_id_eval = active_move_id
	_apply_pose_xfade(delta, state == 4 or in_hit, state == 4 and not in_hit and attack_phase == "active")
	_record_prev_frame_pose(delta)
	_last_eval_state = state
	_last_hit_kind_eval = hit_kind if in_hit else ""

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
				# Savage Berserker D꾹: BOTH massive arms hoisted sky-high overhead, sturdy grounded squat (zero hand overlap, feet planted!)
				out_body_pos = Vector3(vib, -0.05 + absf(sin(t * 14.0)) * 0.012, -0.06)
				out_body_rot = Vector3(-0.06, 0.0, vib * 0.5)
				out_body_scale = Vector3(1.06, 0.98, 1.06)
				_tgt_hips = Vector3(-0.04, 0.0, 0.0)
				_tgt_spine = Vector3(-0.14, 0.0, 0.0)
				_tgt_head = Vector3(0.12, 0.0, 0.0)
				_tgt_sh_r = Vector3(0.0, -0.08, -0.28)
				_tgt_ua_r = Vector3(0.0, 0.34, -1.52)
				_tgt_fa_r = Vector3(0.0, 0.32, -0.14)
				if weapon_archetype in SWORD_ARCHETYPES:
					_tgt_hand_r = Vector3(-0.42, 0.0, 0.0)
				_tgt_sh_l = Vector3(0.0, 0.08, 0.28)
				_tgt_ua_l = Vector3(0.0, -0.34, 1.52)
				_tgt_fa_l = Vector3(0.0, -0.32, 0.14)
				_tgt_th_l = Vector3(-0.34, 0.0, 0.16)
				_tgt_sn_l = Vector3(0.62, 0.0, 0.0)
				_tgt_ft_l = Vector3(-0.26, 0.0, 0.0)
				_tgt_th_r = Vector3(-0.28, 0.0, -0.16)
				_tgt_sn_r = Vector3(0.52, 0.0, 0.0)
				_tgt_ft_r = Vector3(-0.22, 0.0, 0.0)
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
		_hit_snap_pending = false
	out_blend_speed = 22.0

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
		out_blend_speed = 24.0
	elif ph == "windup":
		out_blend_speed = 18.0
	else:
		out_blend_speed = 14.0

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
				out_blend_speed = 24.0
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
				out_blend_speed = 25.0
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
			# Dynamic Airborne/Rising Dragon-Punch (Shoryuken / ZZZ Ellen-style Rising Uppercut!):
			# Coiled midair crouch-tuck Windup -> explosive skyward drive with lead RIGHT knee sharply tucked (~95+ deg),
			# trailing LEFT leg extended diagonally back, torso twisted 45+ deg skyward, right fist driving diagonally up-forward!
			# ZERO straight-legged standing doll pose in midair!
			if ph == "windup":
				out_body_pos = Vector3(0.0, -0.16, -0.06)
				out_body_rot = Vector3(0.28, -0.58, -0.08)
				out_body_scale = Vector3(1.12, 0.84, 1.10)
				_tgt_hips = Vector3(0.26, -0.42, 0.0)
				_tgt_spine = Vector3(0.46, -0.58, -0.08)
				_tgt_head = Vector3(-0.34, 0.72, 0.0)
				_tgt_sh_r = Vector3(0.0, -0.18, 0.28)
				_tgt_ua_r = Vector3(0.0, 0.18, 1.28)
				_tgt_fa_r = Vector3(0.0, 1.62, 0.0)
				if weapon_archetype in SWORD_ARCHETYPES:
					_tgt_hand_r = Vector3(0.55, 0.0, 0.0)
				_tgt_ua_l = Vector3(0.0, -1.18, -0.34)
				_tgt_fa_l = Vector3(0.0, -1.52, 0.0)
				# Compact athletic midair coil-tuck on BOTH legs!
				_tgt_th_r = Vector3(-1.18, 0.0, -0.18)
				_tgt_sn_r = Vector3(1.78, 0.0, 0.0)
				_tgt_ft_r = Vector3(0.38, 0.0, 0.0)
				_tgt_th_l = Vector3(-1.02, 0.0, 0.18)
				_tgt_sn_l = Vector3(1.62, 0.0, 0.0)
				_tgt_ft_l = Vector3(0.35, 0.0, 0.0)
				_tw_hips = 0.96
				_tw_spine = 0.98
				_tw_head = 0.94
				_tw_arm_r = 1.0
				_tw_arm_l = 0.96
				_tw_leg_l = 0.98
				_tw_leg_r = 0.98
			elif ph == "active":
				out_blend_speed = 24.0
				var rise_t: float = clampf(0.48 + ease_out * 0.52, 0.0, 1.0)
				out_body_pos = Vector3(0.0, lerpf(0.04, 0.24, rise_t), lerpf(0.16, 0.34, rise_t))
				out_body_rot = Vector3(lerpf(0.14, -0.20, rise_t), lerpf(-0.36, 0.72, rise_t), lerpf(-0.08, 0.14, rise_t))
				out_body_scale = Vector3(0.92, 1.15, 0.94)
				_tgt_hips = Vector3(lerpf(0.14, -0.18, rise_t), lerpf(-0.18, 0.52, rise_t), lerpf(-0.04, 0.12, rise_t))
				_tgt_spine = Vector3(lerpf(0.22, -0.34, rise_t), lerpf(-0.24, 0.68, rise_t), lerpf(-0.06, 0.14, rise_t))
				_tgt_head = Vector3(lerpf(-0.14, -0.22, rise_t), lerpf(0.28, -0.64, rise_t), 0.0)
				_tgt_sh_r = Vector3(0.0, 0.24, -0.44)
				_tgt_ua_r = Vector3(0.0, lerpf(1.06, 0.96, rise_t), lerpf(0.28, -1.28, rise_t))
				_tgt_fa_r = Vector3(0.0, lerpf(1.18, 0.22, rise_t), 0.0)
				if weapon_archetype in SWORD_ARCHETYPES:
					_tgt_hand_r = Vector3(lerpf(0.25, -0.35, rise_t), 0.0, 0.0)
				_tgt_ua_l = Vector3(0.0, -0.24, -0.96)
				_tgt_fa_l = Vector3(0.0, -1.28, 0.0)
				# Classic Shoryuken asymmetric flying legs: RIGHT knee sharply tucked high (~95+ deg), LEFT leg trailing diagonally back!
				_tgt_th_r = Vector3(lerpf(-1.18, -1.56, rise_t), 0.12, -0.22)
				_tgt_sn_r = Vector3(lerpf(1.78, 1.98, rise_t), 0.0, 0.0)
				_tgt_ft_r = Vector3(0.62, 0.0, 0.0)
				_tgt_th_l = Vector3(lerpf(-0.30, 0.52, rise_t), -0.08, 0.18)
				_tgt_sn_l = Vector3(lerpf(0.75, 0.42, rise_t), 0.0, 0.0)
				_tgt_ft_l = Vector3(0.68, 0.0, 0.0)
				_tw_hips = 0.98
				_tw_spine = 1.0
				_tw_head = 0.94
				_tw_arm_r = 1.0
				_tw_arm_l = 0.96
				_tw_leg_l = 1.0
				_tw_leg_r = 1.0
			else:
				# Graceful athletic midair tucked descent (NEVER bolt-upright straight mannequin legs!)
				out_body_pos = Vector3(0.0, lerpf(0.18, 0.0, p), lerpf(0.24, 0.0, p))
				out_body_rot = Vector3(lerpf(-0.16, 0.04, p), lerpf(0.56, 0.0, p), lerpf(0.10, 0.0, p))
				_tgt_hips = Vector3(lerpf(-0.14, 0.06, p), lerpf(0.40, 0.0, p), 0.0)
				_tgt_spine = Vector3(lerpf(-0.28, 0.08, p), lerpf(0.52, 0.0, p), 0.0)
				_tgt_ua_r = Vector3(0.0, lerpf(0.74, 0.48, p), lerpf(-1.38, 0.65, p))
				_tgt_fa_r = Vector3(0.0, lerpf(0.28, 1.28, p), 0.0)
				_tgt_ua_l = Vector3(0.0, lerpf(-0.28, -0.78, p), lerpf(-0.92, -0.58, p))
				_tgt_fa_l = Vector3(0.0, -1.25, 0.0)
				_tgt_th_r = Vector3(lerpf(-1.48, -0.68, p), 0.0, -0.16)
				_tgt_sn_r = Vector3(lerpf(1.88, 1.15, p), 0.0, 0.0)
				_tgt_ft_r = Vector3(lerpf(0.55, 0.25, p), 0.0, 0.0)
				_tgt_th_l = Vector3(lerpf(0.42, -0.45, p), 0.0, 0.14)
				_tgt_sn_l = Vector3(lerpf(0.45, 0.88, p), 0.0, 0.0)
				_tgt_ft_l = Vector3(lerpf(0.55, 0.20, p), 0.0, 0.0)
				_tw_hips = 0.90 * (1.0 - p * 0.45)
				_tw_spine = 0.92 * (1.0 - p * 0.45)
				_tw_arm_r = 0.94 * (1.0 - p * 0.45)
				_tw_arm_l = 0.88 * (1.0 - p * 0.45)
				_tw_leg_r = 0.96 * (1.0 - p * 0.35)
				_tw_leg_l = 0.94 * (1.0 - p * 0.35)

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
				out_blend_speed = 26.0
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
				out_blend_speed = 24.0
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
				out_blend_speed = 26.0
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
				out_blend_speed = 25.0
				var drop_t: float = clampf(0.42 + ease_out * 0.58, 0.0, 1.0)
				out_body_pos = Vector3(0.0, lerpf(0.20, -0.02, drop_t), lerpf(0.14, 0.38, drop_t))
				out_body_rot = Vector3(lerpf(-0.14, 0.34, drop_t), 0.12, 0.0)
				out_body_scale = Vector3(lerpf(0.94, 1.16, drop_t), lerpf(1.10, 0.84, drop_t), lerpf(0.94, 1.16, drop_t))
				_tgt_hips = Vector3(0.22 * drop_t, 0.12, 0.0)
				_tgt_spine = Vector3(lerpf(-0.16, 0.58, drop_t), 0.20, 0.0)
				_tgt_head = Vector3(-0.28 * drop_t, -0.22, 0.0)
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
					# Unmistakable high-to-low crashing downward heel-drop axe slam (starts overhead -2.06 -> slams straight down to -0.20!)
					_tgt_th_r = Vector3(lerpf(-2.06, -0.20, drop_t), 0.04, -0.10)
					_tgt_sn_r = Vector3(lerpf(0.12, 0.48, drop_t), 0.0, 0.0)
					_tgt_ft_r = Vector3(lerpf(0.45, -0.18, drop_t), 0.0, 0.0)
					_tgt_th_l = Vector3(lerpf(-0.62, 0.36, drop_t), 0.0, 0.14)
					_tgt_sn_l = Vector3(lerpf(1.18, 0.54, drop_t), 0.0, 0.0)
					_tgt_ua_r = Vector3(0.0, lerpf(0.55, 1.32, drop_t), lerpf(-1.15, 0.62, drop_t))
					_tgt_fa_r = Vector3(0.0, 0.16, 0.0)
					_tgt_ua_l = Vector3(0.0, -0.45, -0.78)
					_tgt_fa_l = Vector3(0.0, -1.35, 0.0)
				_tw_hips = 0.94
				_tw_spine = 0.98
				_tw_head = 0.90
				_tw_leg_r = 1.0
				_tw_leg_l = 0.94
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
				out_blend_speed = 24.0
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
				out_blend_speed = 22.0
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
				out_blend_speed = 25.0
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
				out_blend_speed = 26.0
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
				out_blend_speed = 24.0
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
				out_blend_speed = 25.0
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
				out_blend_speed = 25.0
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
				out_blend_speed = 25.0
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
				out_blend_speed = 25.0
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
				out_blend_speed = 22.0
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
				var ram_heavy_pad: float = 0.28 if body_morph_profile == "body_heavy" else 0.0
				out_body_pos = Vector3(0.0, -0.02, 0.42)
				out_body_rot = Vector3(0.24, 0.92, -0.14)
				out_body_scale = Vector3(1.08, 0.95, 1.15)
				_tgt_spine = Vector3(0.24, 0.42, -0.18)
				_tgt_head = Vector3(-0.22, -0.92, 0.0)
				_tgt_ua_r = Vector3(0.0, 1.05 - ram_heavy_pad, 0.82 - ram_heavy_pad * 0.5)
				_tgt_fa_r = Vector3(0.0, 1.72 - ram_heavy_pad * 1.35, 0.0)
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
		if _bone_idx[BoneSlot.HEAD] >= 0:
			_apply_rest_target(BoneSlot.NECK, _cur_head * 0.35, _w_head)
			_apply_rest_target(BoneSlot.HEAD, _cur_head * 0.65, _w_head)
		else:
			_apply_rest_target(BoneSlot.NECK, _cur_head * 0.85, _w_head)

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
