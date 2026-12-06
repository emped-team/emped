extends RefCounted

const CSD := preload("res://scripts/character_style_data.gd")
const VFX := preload("res://scripts/vfx_helper.gd")
const SFX := preload("res://scripts/sfx_helper.gd")

static var _motion_sync_cache: Dictionary = {}


static func _get_motion_sync_table() -> Dictionary:
	if not _motion_sync_cache.is_empty():
		return _motion_sync_cache
	# Per-accessory × 13-slot table: [motion_style, emit_socket, base_imp, awk_imp, hit_reaction_kind]
	# Optional "_awk" / "_s1" / "_s2" keys override Awakened or Stage-1/Stage-2 forms.
	_motion_sync_cache = {
		CSD.AccessoryId.OP_KAIDO: {
			"c1": ["cross_right", "weapon_tip", 6.5, 9.5, "light"],
			"c1_s1": ["cross_right", "right_hand", 8.5, 8.5, "light"],
			"c2": ["spin_slash_360", "weapon_tip", 7.5, 10.5, "light"],
			"c2_s1": ["beam_cast", "mouth", 4.0, 4.0, "light"],
			"c2_s2": ["rapid_flurry", "weapon_tip", 10.5, 10.5, "light"],
			"c3": ["overhead_slam", "weapon_tip", 8.5, 11.0, "heavy"],
			"c3_s1": ["rapid_flurry", "right_hand", 9.5, 9.5, "heavy"],
			"c3_s2": ["spin_slash_360", "weapon_tip", 11.0, 11.0, "heavy"],
			"c4": ["spin_slash_360", "weapon_tip", 9.5, 11.5, "heavy"],
			"c4_s1": ["spin_slash_360", "chest", 10.5, 10.5, "heavy"],
			"c4_s2": ["iaido_draw_slash", "weapon_tip", 11.5, 11.5, "heavy"],
			"c5": ["overhead_slam", "weapon_tip", 10.5, 12.5, "knockback"],
			"c5_s1": ["overhead_slam", "mouth", 11.0, 11.0, "knockback"],
			"cx_branch": ["uppercut_launch", "weapon_tip", 8.0, 10.0, "launch"],
			"cx_branch_s1": ["uppercut_launch", "chest", 9.0, 9.0, "launch"],
			"x1": ["cross_right", "weapon_tip", 6.0, 8.5, "heavy"],
			"x1_s1": ["cross_right", "right_hand", 7.5, 7.5, "heavy"],
			"x2": ["uppercut_launch", "weapon_tip", 7.5, 9.5, "launch"],
			"x2_s1": ["uppercut_launch", "chest", 8.5, 8.5, "launch"],
			"x3": ["overhead_slam", "weapon_tip", 9.0, 11.0, "knockback"],
			"x3_s1": ["beam_cast", "mouth", 6.0, 6.0, "knockback"],
			"d_c": ["iaido_draw_slash", "weapon_tip", 11.5, 13.5, "light"],
			"d_c_s1": ["dash_shoulder_ram", "mouth", 12.5, 12.5, "light"],
			"d_x": ["dash_shoulder_ram", "weapon_tip", 14.5, 16.0, "knockback"],
			"d_x_s1": ["dash_shoulder_ram", "chest", 15.5, 15.5, "knockback"],
			"air_c": ["overhead_slam", "weapon_tip", 4.0, 5.0, "light"],
			"air_c_s1": ["beam_cast", "mouth", 3.0, 3.0, "light"],
			"air_x": ["overhead_slam", "weapon_tip", 5.0, 6.5, "ground_bounce"],
			"air_x_s1": ["air_dive_kick", "chest", 6.0, 6.0, "ground_bounce"],
		},
		CSD.AccessoryId.RUBBER_FIST: {
			"c1": ["jab_left", "left_hand", 4.6, 5.4, "light"],
			"c2": ["cross_right", "right_hand", 5.2, 5.8, "light"],
			"c3": ["rapid_flurry", "right_hand", 5.4, 6.2, "heavy"],
			"c4": ["roundhouse_kick", "right_foot", 5.8, 6.8, "heavy"],
			"c5": ["beam_cast", "chest", 8.2, 9.0, "knockback"],
			"cx_branch": ["roundhouse_kick", "right_foot", 7.2, 8.0, "launch"],
			"x1": ["cross_right", "right_hand", 6.2, 7.0, "heavy"],
			"x2": ["uppercut_launch", "right_hand", 7.4, 8.2, "launch"],
			"x3": ["beam_cast", "right_hand", 8.5, 9.2, "knockback"],
			"x3_awk": ["overhead_slam", "right_hand", 9.0, 9.5, "knockback"],
			"d_c": ["cross_right", "right_hand", 10.2, 11.2, "light"],
			"d_x": ["dash_shoulder_ram", "chest", 11.5, 12.5, "launch"],
			"d_x_awk": ["overhead_slam", "right_hand", 12.0, 12.8, "launch"],
			"air_c": ["roundhouse_kick", "right_foot", 4.2, 4.8, "light"],
			"air_x": ["air_dive_kick", "right_foot", 3.5, 4.0, "ground_bounce"],
		},
		CSD.AccessoryId.WIND_KATANA: {
			"c1": ["iaido_draw_slash", "weapon_tip", 6.5, 7.5, "light"],
			"c2": ["cross_right", "left_weapon_tip", 8.0, 8.5, "light"],
			"c3": ["rapid_flurry", "weapon_tip", 8.5, 9.5, "light"],
			"c4": ["spin_slash_360", "weapon_tip", 9.0, 10.0, "heavy"],
			"c5": ["overhead_slam", "weapon_tip", 10.5, 12.0, "knockback"],
			"c5_awk": ["iaido_draw_slash", "weapon_tip", 12.0, 12.0, "knockback"],
			"cx_branch": ["uppercut_launch", "weapon_tip", 7.5, 8.5, "launch"],
			"x1": ["cross_right", "weapon_tip", 8.0, 9.0, "heavy"],
			"x2": ["uppercut_launch", "weapon_tip", 7.0, 8.0, "launch"],
			"x3": ["iaido_draw_slash", "weapon_tip", 13.5, 15.0, "knockback"],
			"d_c": ["iaido_draw_slash", "weapon_tip", 12.5, 14.0, "light"],
			"d_x": ["spin_slash_360", "weapon_tip", 14.0, 15.5, "knockback"],
			"d_x_awk": ["iaido_draw_slash", "weapon_tip", 15.5, 15.5, "knockback"],
			"air_c": ["cross_right", "weapon_tip", 4.5, 5.5, "light"],
			"air_x": ["overhead_slam", "weapon_tip", 10.5, 11.5, "ground_bounce"],
		},
		CSD.AccessoryId.FLAME_GAUNTLET: {
			"c1": ["jab_left", "left_hand", 6.6, 7.2, "light"],
			"c2": ["cross_right", "right_hand", 7.8, 8.4, "light"],
			"c2_awk": ["rapid_flurry", "right_hand", 8.4, 8.4, "light"],
			"c3": ["beam_cast", "right_hand", 5.5, 6.0, "light"],
			"c4": ["rapid_flurry", "right_hand", 9.5, 10.2, "heavy"],
			"c4_awk": ["spin_slash_360", "right_hand", 10.2, 10.2, "heavy"],
			"c5": ["overhead_slam", "right_hand", 11.2, 12.0, "knockback"],
			"cx_branch": ["roundhouse_kick", "right_foot", 8.8, 9.6, "launch"],
			"x1": ["cross_right", "right_hand", 7.5, 8.2, "heavy"],
			"x2": ["uppercut_launch", "right_hand", 8.6, 9.4, "launch"],
			"x3": ["overhead_slam", "right_hand", 9.2, 10.0, "knockback"],
			"d_c": ["jab_left", "left_hand", 12.5, 13.5, "light"],
			"d_c_awk": ["rapid_flurry", "right_hand", 13.5, 13.5, "light"],
			"d_x": ["dash_shoulder_ram", "chest", 14.0, 15.5, "knockback"],
			"air_c": ["beam_cast", "right_hand", 3.5, 4.5, "light"],
			"air_x": ["overhead_slam", "right_hand", 6.0, 7.5, "ground_bounce"],
		},
		CSD.AccessoryId.OP_SHANKS: {
			"c1": ["iaido_draw_slash", "weapon_tip", 4.5, 5.5, "light"],
			"c2": ["cross_right", "weapon_tip", 5.0, 6.0, "light"],
			"c3": ["spin_slash_360", "weapon_tip", 6.5, 7.5, "light"],
			"c3_awk": ["beam_cast", "weapon_tip", 7.5, 7.5, "heavy"],
			"c4": ["uppercut_launch", "weapon_tip", 6.0, 7.0, "heavy"],
			"c5": ["overhead_slam", "weapon_tip", 9.5, 11.0, "knockback"],
			"cx_branch": ["uppercut_launch", "weapon_tip", 6.5, 7.5, "launch"],
			"x1": ["iaido_draw_slash", "weapon_tip", 7.0, 8.0, "heavy"],
			"x2": ["uppercut_launch", "weapon_tip", 7.5, 8.5, "launch"],
			"x3": ["overhead_slam", "weapon_tip", 10.0, 11.5, "knockback"],
			"d_c": ["iaido_draw_slash", "weapon_tip", 11.0, 12.5, "light"],
			"d_x": ["iaido_draw_slash", "weapon_tip", 13.5, 15.0, "knockback"],
			"air_c": ["cross_right", "weapon_tip", 3.5, 4.5, "light"],
			"air_x": ["overhead_slam", "weapon_tip", 5.0, 6.0, "ground_bounce"],
		},
		CSD.AccessoryId.OP_LAW: {
			"c1": ["iaido_draw_slash", "weapon_tip", 4.5, 5.5, "light"],
			"c2": ["cross_right", "weapon_tip", 5.0, 6.5, "light"],
			"c2_awk": ["rapid_flurry", "weapon_tip", 6.5, 6.5, "light"],
			"c3": ["jab_left", "left_hand", 5.5, 5.0, "light"],
			"c3_awk": ["beam_cast", "weapon_tip", 5.0, 5.0, "heavy"],
			"c4": ["spin_slash_360", "weapon_tip", 6.5, 8.0, "heavy"],
			"c5": ["overhead_slam", "weapon_tip", 8.5, 10.0, "knockback"],
			"cx_branch": ["uppercut_launch", "weapon_tip", 5.0, 5.5, "launch"],
			"x1": ["cross_right", "weapon_tip", 6.5, 7.5, "heavy"],
			"x2": ["uppercut_launch", "weapon_tip", 6.5, 7.5, "launch"],
			"x3": ["spin_slash_360", "weapon_tip", 9.0, 11.0, "knockback"],
			"x3_awk": ["rapid_flurry", "weapon_tip", 11.0, 11.0, "knockback"],
			"d_c": ["cross_right", "weapon_tip", 10.0, 11.5, "light"],
			"d_x": ["iaido_draw_slash", "weapon_tip", 14.0, 15.5, "knockback"],
			"air_c": ["spin_slash_360", "weapon_tip", 3.0, 3.5, "light"],
			"air_x": ["overhead_slam", "weapon_tip", 4.0, 4.5, "ground_bounce"],
		},
		CSD.AccessoryId.ADMIRAL_MAGMA: {
			"c1": ["jab_left", "left_hand", 4.2, 5.0, "light"],
			"c2": ["cross_right", "right_hand", 4.8, 5.6, "light"],
			"c2_awk": ["rapid_flurry", "right_hand", 5.6, 5.6, "light"],
			"c3": ["rasengan_charge", "right_hand", 5.8, 4.5, "heavy"],
			"c3_awk": ["beam_cast", "right_hand", 4.5, 4.5, "heavy"],
			"c4": ["overhead_slam", "right_hand", 7.2, 8.2, "heavy"],
			"c5": ["rasengan_charge", "right_hand", 9.5, 10.5, "knockback"],
			"cx_branch": ["uppercut_launch", "right_hand", 6.4, 7.4, "launch"],
			"x1": ["cross_right", "right_hand", 6.0, 7.0, "heavy"],
			"x2": ["uppercut_launch", "right_hand", 6.8, 7.6, "launch"],
			"x3": ["overhead_slam", "right_hand", 8.0, 9.0, "knockback"],
			"d_c": ["cross_right", "right_hand", 10.5, 11.5, "heavy"],
			"d_x": ["dash_shoulder_ram", "chest", 13.5, 14.5, "knockback"],
			"air_c": ["cross_right", "right_hand", 4.0, 2.5, "light"],
			"air_c_awk": ["beam_cast", "right_hand", 2.5, 2.5, "light"],
			"air_x": ["overhead_slam", "right_hand", 6.5, 7.5, "ground_bounce"],
		},
		CSD.AccessoryId.ADMIRAL_ICE: {
			"c1": ["jab_left", "left_hand", 5.5, 6.5, "light"],
			"c1_awk": ["jab_left", "weapon_tip", 6.5, 6.5, "light"],
			"c2": ["iaido_draw_slash", "weapon_tip", 7.0, 7.0, "light"],
			"c3": ["cross_right", "right_hand", 7.5, 6.0, "heavy"],
			"c3_awk": ["beam_cast", "weapon_tip", 6.0, 6.0, "heavy"],
			"c4": ["spin_slash_360", "weapon_tip", 8.5, 8.5, "heavy"],
			"c5": ["overhead_slam", "weapon_tip", 9.5, 10.5, "knockback"],
			"cx_branch": ["uppercut_launch", "left_hand", 8.0, 8.0, "launch"],
			"x1": ["iaido_draw_slash", "weapon_tip", 7.5, 7.5, "heavy"],
			"x2": ["uppercut_launch", "weapon_tip", 8.0, 8.0, "launch"],
			"x3": ["overhead_slam", "weapon_tip", 9.5, 9.5, "knockback"],
			"d_c": ["iaido_draw_slash", "weapon_tip", 12.2, 13.2, "light"],
			"d_c_awk": ["iaido_draw_slash", "weapon_tip", 13.2, 13.2, "heavy"],
			"d_x": ["dash_shoulder_ram", "chest", 14.5, 14.5, "knockback"],
			"air_c": ["iaido_draw_slash", "weapon_tip", 3.5, 2.5, "light"],
			"air_c_awk": ["kunai_throw", "weapon_tip", 2.5, 2.5, "light"],
			"air_x": ["overhead_slam", "weapon_tip", 3.5, 4.5, "ground_bounce"],
			"air_x_awk": ["air_dive_kick", "right_foot", 4.5, 4.5, "ground_bounce"],
		},
		CSD.AccessoryId.ADMIRAL_LIGHT: {
			"c1": ["roundhouse_kick", "right_foot", 4.0, 4.5, "light"],
			"c2": ["iaido_draw_slash", "weapon_tip", 4.5, 5.0, "light"],
			"c3": ["beam_cast", "left_hand", 1.5, 1.5, "light"],
			"c4": ["spin_slash_360", "right_foot", 4.5, 5.5, "heavy"],
			"c5": ["roundhouse_kick", "right_foot", 5.5, 6.5, "knockback"],
			"cx_branch": ["uppercut_launch", "right_foot", 5.0, 5.5, "launch"],
			"x1": ["iaido_draw_slash", "weapon_tip", 4.5, 5.5, "heavy"],
			"x2": ["uppercut_launch", "right_foot", 5.5, 6.5, "launch"],
			"x3": ["beam_cast", "left_hand", 1.5, 1.5, "knockback"],
			"d_c": ["roundhouse_kick", "right_foot", 9.0, 10.5, "light"],
			"d_x": ["air_dive_kick", "right_foot", 13.5, 15.0, "knockback"],
			"air_c": ["beam_cast", "left_hand", 1.0, 1.0, "light"],
			"air_x": ["air_dive_kick", "right_foot", 10.5, 12.0, "ground_bounce"],
		},
		CSD.AccessoryId.GRAVITY_HAMMER: {
			"c1": ["iaido_draw_slash", "weapon_tip", 5.8, 6.6, "light"],
			"c2": ["spin_slash_360", "weapon_tip", 5.8, 6.8, "light"],
			"c3": ["overhead_slam", "weapon_tip", 6.0, 7.2, "heavy"],
			"c4": ["cross_right", "weapon_tip", 8.6, 9.6, "heavy"],
			"c5": ["overhead_slam", "weapon_tip", 9.2, 10.6, "knockback"],
			"cx_branch": ["uppercut_launch", "weapon_tip", 7.0, 8.0, "launch"],
			"x1": ["iaido_draw_slash", "weapon_tip", 6.5, 7.5, "heavy"],
			"x2": ["uppercut_launch", "weapon_tip", 7.5, 8.5, "launch"],
			"x3": ["overhead_slam", "weapon_tip", 9.0, 10.5, "knockback"],
			"d_c": ["iaido_draw_slash", "weapon_tip", 11.5, 13.0, "light"],
			"d_x": ["dash_shoulder_ram", "chest", 14.5, 16.0, "knockback"],
			"air_c": ["spin_slash_360", "weapon_tip", 3.0, 4.0, "light"],
			"air_x": ["overhead_slam", "weapon_tip", 2.0, 3.0, "ground_bounce"],
		},
		CSD.AccessoryId.RASENGAN_SCROLL: {
			"c1": ["jab_left", "left_hand", 6.6, 7.2, "light"],
			"c2": ["cross_right", "right_hand", 7.8, 8.4, "light"],
			"c3": ["roundhouse_kick", "right_foot", 7.8, 8.4, "light"],
			"c4": ["spin_slash_360", "right_foot", 9.8, 10.4, "heavy"],
			"c4_awk": ["spin_slash_360", "right_hand", 10.4, 10.4, "heavy"],
			"c5": ["rasengan_charge", "right_hand", 9.8, 10.4, "knockback"],
			"cx_branch": ["uppercut_launch", "right_foot", 4.5, 5.0, "launch"],
			"x1": ["cross_right", "right_hand", 9.2, 9.8, "heavy"],
			"x2": ["uppercut_launch", "right_hand", 8.0, 8.5, "launch"],
			"x3": ["rasengan_charge", "right_hand", 11.5, 12.5, "knockback"],
			"d_c": ["roundhouse_kick", "right_foot", 13.0, 14.0, "light"],
			"d_x": ["rasengan_charge", "right_hand", 15.0, 15.5, "knockback"],
			"air_c": ["roundhouse_kick", "right_foot", 4.0, 4.5, "light"],
			"air_x": ["air_dive_kick", "right_foot", 3.5, 4.0, "ground_bounce"],
		},
		CSD.AccessoryId.LIGHTNING_CLAW: {
			"c1": ["iaido_draw_slash", "weapon_tip", 8.2, 9.0, "light"],
			"c2": ["rapid_flurry", "right_hand", 9.6, 10.4, "light"],
			"c3": ["kunai_throw", "right_hand", 9.6, 10.4, "light"],
			"c4": ["roundhouse_kick", "right_foot", 11.2, 12.0, "heavy"],
			"c4_awk": ["spin_slash_360", "chest", 12.0, 12.0, "heavy"],
			"c5": ["cross_right", "right_hand", 12.8, 14.0, "knockback"],
			"cx_branch": ["uppercut_launch", "right_foot", 7.2, 8.0, "launch"],
			"x1": ["iaido_draw_slash", "weapon_tip", 6.8, 7.8, "heavy"],
			"x2": ["uppercut_launch", "left_hand", 7.4, 8.4, "launch"],
			"x3": ["overhead_slam", "weapon_tip", 9.6, 10.4, "knockback"],
			"d_c": ["cross_right", "right_hand", 12.2, 13.4, "light"],
			"d_x": ["iaido_draw_slash", "weapon_tip", 14.5, 15.5, "knockback"],
			"air_c": ["iaido_draw_slash", "weapon_tip", 4.5, 4.5, "light"],
			"air_c_awk": ["kunai_throw", "right_hand", 4.5, 4.5, "light"],
			"air_x": ["air_dive_kick", "right_foot", 3.5, 4.5, "ground_bounce"],
		},
		CSD.AccessoryId.NARUTO_ITACHI: {
			"c1": ["jab_left", "left_hand", 4.5, 6.0, "light"],
			"c1_awk": ["iaido_draw_slash", "weapon_tip", 6.0, 6.0, "light"],
			"c2": ["cross_right", "right_hand", 6.0, 7.5, "light"],
			"c2_awk": ["spin_slash_360", "weapon_tip", 7.5, 7.5, "light"],
			"c3": ["kunai_throw", "right_hand", 5.0, 4.5, "light"],
			"c3_awk": ["beam_cast", "weapon_tip", 4.5, 4.5, "light"],
			"c4": ["spin_slash_360", "right_hand", 7.5, 8.5, "heavy"],
			"c4_awk": ["iaido_draw_slash", "weapon_tip", 8.5, 8.5, "heavy"],
			"c5": ["beam_cast", "chest", 5.5, 9.0, "knockback"],
			"c5_awk": ["overhead_slam", "weapon_tip", 9.0, 9.0, "knockback"],
			"cx_branch": ["uppercut_launch", "right_foot", 7.0, 7.5, "launch"],
			"cx_branch_awk": ["uppercut_launch", "left_hand", 7.5, 7.5, "launch"],
			"x1": ["iaido_draw_slash", "right_hand", 8.5, 9.0, "heavy"],
			"x1_awk": ["iaido_draw_slash", "weapon_tip", 9.0, 9.0, "heavy"],
			"x2": ["beam_cast", "right_hand", 3.5, 8.0, "launch"],
			"x2_awk": ["uppercut_launch", "weapon_tip", 8.0, 8.0, "launch"],
			"x3": ["spin_slash_360", "right_hand", 9.5, 10.0, "knockback"],
			"x3_awk": ["overhead_slam", "weapon_tip", 10.0, 10.0, "knockback"],
			"d_c": ["dash_shoulder_ram", "chest", 12.5, 13.5, "light"],
			"d_c_awk": ["iaido_draw_slash", "weapon_tip", 13.5, 13.5, "light"],
			"d_x": ["iaido_draw_slash", "right_hand", 14.5, 15.5, "knockback"],
			"d_x_awk": ["spin_slash_360", "weapon_tip", 15.5, 15.5, "knockback"],
			"air_c": ["kunai_throw", "right_hand", 1.5, 3.5, "light"],
			"air_c_awk": ["iaido_draw_slash", "weapon_tip", 3.5, 3.5, "light"],
			"air_x": ["air_dive_kick", "right_foot", 11.0, 12.0, "ground_bounce"],
			"air_x_awk": ["overhead_slam", "weapon_tip", 12.0, 12.0, "ground_bounce"],
		},
		CSD.AccessoryId.NARUTO_PAIN: {
			"c1": ["jab_left", "left_hand", 6.6, 7.2, "light"],
			"c2": ["cross_right", "right_hand", 7.8, 8.4, "light"],
			"c3": ["beam_cast", "chest", 5.0, 5.5, "light"],
			"c4": ["spin_slash_360", "weapon_tip", 9.8, 10.4, "heavy"],
			"c5": ["overhead_slam", "weapon_tip", 9.8, 10.4, "knockback"],
			"cx_branch": ["uppercut_launch", "right_hand", 4.5, 5.2, "launch"],
			"x1": ["cross_right", "right_hand", 5.5, 6.2, "heavy"],
			"x2": ["uppercut_launch", "left_hand", 4.0, 4.8, "launch"],
			"x3": ["beam_cast", "chest", 2.5, 3.0, "knockback"],
			"d_c": ["jab_left", "left_hand", 12.0, 13.5, "light"],
			"d_c_awk": ["rapid_flurry", "weapon_tip", 13.5, 13.5, "light"],
			"d_x": ["dash_shoulder_ram", "chest", 14.5, 16.0, "knockback"],
			"air_c": ["spin_slash_360", "weapon_tip", 3.0, 2.0, "light"],
			"air_c_awk": ["kunai_throw", "right_hand", 2.0, 2.0, "light"],
			"air_x": ["overhead_slam", "right_hand", 2.5, 3.0, "ground_bounce"],
		},
		CSD.AccessoryId.LOL_YASUO: {
			"c1": ["iaido_draw_slash", "weapon_tip", 7.6, 8.4, "light"],
			"c2": ["cross_right", "weapon_tip", 9.0, 9.8, "light"],
			"c3": ["rapid_flurry", "weapon_tip", 9.0, 9.8, "light"],
			"c4": ["uppercut_launch", "weapon_tip", 11.2, 12.0, "launch"],
			"c5": ["overhead_slam", "weapon_tip", 11.2, 12.2, "knockback"],
			"cx_branch": ["uppercut_launch", "weapon_tip", 8.0, 8.8, "launch"],
			"x1": ["iaido_draw_slash", "weapon_tip", 9.2, 10.0, "heavy"],
			"x2": ["uppercut_launch", "weapon_tip", 9.2, 10.2, "launch"],
			"x3": ["overhead_slam", "weapon_tip", 11.0, 12.0, "knockback"],
			"d_c": ["iaido_draw_slash", "weapon_tip", 12.5, 13.5, "light"],
			"d_x": ["spin_slash_360", "weapon_tip", 14.0, 15.0, "launch"],
			"air_c": ["cross_right", "weapon_tip", 4.5, 5.5, "light"],
			"air_x": ["overhead_slam", "weapon_tip", 6.0, 7.0, "ground_bounce"],
		},
		CSD.AccessoryId.LOL_LEESIN: {
			"c1": ["jab_left", "left_hand", 4.5, 5.5, "light"],
			"c2": ["cross_right", "right_hand", 5.5, 6.5, "light"],
			"c3": ["spin_slash_360", "right_foot", 7.5, 8.5, "light"],
			"c4": ["roundhouse_kick", "right_foot", 8.5, 9.5, "light"],
			"c5": ["overhead_slam", "right_hand", 11.0, 12.5, "knockback"],
			"cx_branch": ["uppercut_launch", "right_foot", 9.0, 10.0, "launch"],
			"x1": ["cross_right", "right_hand", 8.0, 9.0, "heavy"],
			"x2": ["uppercut_launch", "right_foot", 9.5, 10.5, "launch"],
			"x3": ["overhead_slam", "right_hand", 10.5, 12.0, "knockback"],
			"d_c": ["dash_shoulder_ram", "chest", 12.0, 13.5, "light"],
			"d_x": ["roundhouse_kick", "right_foot", 14.5, 15.5, "knockback"],
			"air_c": ["roundhouse_kick", "right_foot", 4.0, 5.0, "light"],
			"air_x": ["air_dive_kick", "right_foot", 6.0, 7.0, "ground_bounce"],
		},
		CSD.AccessoryId.LOL_ZED: {
			"c1": ["jab_left", "left_hand", 4.5, 5.5, "light"],
			"c2": ["cross_right", "right_hand", 5.5, 6.5, "light"],
			"c3": ["iaido_draw_slash", "weapon_tip", 5.8, 6.5, "light"],
			"c4": ["spin_slash_360", "weapon_tip", 7.2, 8.2, "heavy"],
			"c5": ["overhead_slam", "weapon_tip", 9.0, 10.0, "knockback"],
			"cx_branch": ["uppercut_launch", "weapon_tip", 6.5, 7.5, "launch"],
			"x1": ["cross_right", "weapon_tip", 6.2, 7.2, "heavy"],
			"x2": ["uppercut_launch", "weapon_tip", 7.0, 8.0, "launch"],
			"x3": ["iaido_draw_slash", "weapon_tip", 8.5, 9.5, "knockback"],
			"d_c": ["spin_slash_360", "weapon_tip", 10.5, 11.5, "light"],
			"d_x": ["iaido_draw_slash", "weapon_tip", 11.0, 12.0, "launch"],
			"air_c": ["cross_right", "weapon_tip", 3.2, 3.8, "light"],
			"air_x": ["air_dive_kick", "right_foot", 7.5, 8.5, "ground_bounce"],
		},
		CSD.AccessoryId.LOL_LUX: {
			"c1": ["iaido_draw_slash", "weapon_tip", 3.0, 3.5, "light"],
			"c2": ["cross_right", "weapon_tip", 5.8, 6.5, "light"],
			"c2_awk": ["beam_cast", "weapon_tip", 6.5, 6.5, "light"],
			"c3": ["kunai_throw", "weapon_tip", 3.5, 4.0, "light"],
			"c4": ["spin_slash_360", "weapon_tip", 7.5, 8.0, "heavy"],
			"c5": ["beam_cast", "weapon_tip", 6.5, 7.5, "knockback"],
			"cx_branch": ["uppercut_launch", "weapon_tip", 5.5, 6.5, "launch"],
			"x1": ["cross_right", "weapon_tip", 7.0, 8.0, "heavy"],
			"x2": ["uppercut_launch", "weapon_tip", 6.0, 7.0, "launch"],
			"x3": ["beam_cast", "weapon_tip", 3.5, 4.0, "knockback"],
			"d_c": ["cross_right", "weapon_tip", 11.5, 12.5, "light"],
			"d_c_awk": ["beam_cast", "weapon_tip", 12.5, 12.5, "light"],
			"d_x": ["dash_shoulder_ram", "chest", 14.0, 15.5, "knockback"],
			"air_c": ["beam_cast", "weapon_tip", 2.5, 3.0, "light"],
			"air_x": ["overhead_slam", "weapon_tip", 3.5, 4.0, "ground_bounce"],
		},
		CSD.AccessoryId.CYBER_BLADE: {
			"c1": ["iaido_draw_slash", "weapon_tip", 4.5, 5.5, "light"],
			"c2": ["cross_right", "weapon_tip", 5.5, 6.5, "light"],
			"c3": ["beam_cast", "weapon_tip", 6.0, 7.0, "light"],
			"c4": ["spin_slash_360", "weapon_tip", 7.0, 8.0, "light"],
			"c5": ["overhead_slam", "weapon_tip", 9.5, 11.0, "knockback"],
			"cx_branch": ["uppercut_launch", "weapon_tip", 5.0, 6.0, "launch"],
			"x1": ["iaido_draw_slash", "weapon_tip", 5.5, 6.5, "heavy"],
			"x2": ["uppercut_launch", "weapon_tip", 6.0, 7.0, "launch"],
			"x3": ["beam_cast", "weapon_tip", 7.5, 9.0, "knockback"],
			"d_c": ["iaido_draw_slash", "weapon_tip", 11.5, 13.0, "light"],
			"d_x": ["dash_shoulder_ram", "chest", 14.5, 16.0, "knockback"],
			"air_c": ["cross_right", "weapon_tip", 3.5, 4.5, "light"],
			"air_x": ["overhead_slam", "weapon_tip", 4.0, 5.0, "ground_bounce"],
		},
	}
	return _motion_sync_cache


static func _slot_key_from_parts(slot_kind: String, step: int) -> String:
	match slot_kind:
		"c":
			return "c%d" % clampi(step + 1, 1, 5)
		"x":
			return "x%d" % clampi(step + 1, 1, 3)
		"cx_branch":
			return "cx_branch"
		_:
			return slot_kind


static func resolve_motion_sync(
	mv: Dictionary,
	acc_id: int,
	slot_key: String,
	is_awakened: bool,
	awakening_stage: int
) -> void:
	var all_tbl := _get_motion_sync_table()
	if not all_tbl.has(acc_id):
		return
	var char_tbl: Dictionary = all_tbl[acc_id]
	var rec: Array = []
	if is_awakened:
		if acc_id == CSD.AccessoryId.OP_KAIDO:
			var stage_key := "%s_s2" % slot_key if awakening_stage >= 2 else "%s_s1" % slot_key
			if char_tbl.has(stage_key):
				rec = char_tbl[stage_key]
		if rec.is_empty():
			var awk_key := "%s_awk" % slot_key
			if char_tbl.has(awk_key):
				rec = char_tbl[awk_key]
	if rec.is_empty() and char_tbl.has(slot_key):
		rec = char_tbl[slot_key]
	if rec.size() < 5:
		return
	var imp: float = snappedf(float(rec[3] if is_awakened else rec[2]) * 0.72, 0.05)
	mv["motion_style"] = str(rec[0])
	mv["emit_socket"] = str(rec[1])
	mv["step_in_impulse"] = imp
	mv["lunge_speed"] = imp
	mv["hit_reaction_kind"] = str(rec[4])


static func _pick_label(labels: Array[String], step: int) -> String:
	if labels.is_empty():
		return ""
	return labels[clampi(step, 0, labels.size() - 1)]


static func _apply_multi_hit(mv: Dictionary, desired_hits: int, total_bonus: float = 0.0) -> void:
	var cur_hits: int = maxi(1, int(mv.get("hits", 1)))
	var cur_dmg: float = float(mv.get("damage", 2.0))
	var scaled_bonus: float = total_bonus * 0.25
	if desired_hits <= cur_hits:
		mv["hits"] = cur_hits
		mv["damage"] = snappedf(maxf(1.5, cur_dmg + (scaled_bonus / float(cur_hits))), 0.1)
		return
	var total_dmg: float = cur_dmg * float(cur_hits) + scaled_bonus
	# Slight multi-hit scaling so 2-hit flourishes feel crisp and stay within low-damage tier
	var per_hit: float = maxf(1.5, (total_dmg * 1.05) / float(desired_hits))
	mv["hits"] = desired_hits
	mv["damage"] = snappedf(per_hit, 0.1)
	mv["active"] = maxf(float(mv.get("active", 0.16)), 0.21)


static func _tune_launcher(mv: Dictionary, min_kbv: float, min_hitstun: float = 0.72) -> void:
	mv["kb_vert"] = maxf(float(mv.get("kb_vert", 6.0)), min_kbv)
	mv["hitstun"] = maxf(float(mv.get("hitstun", 0.55)), min_hitstun)
	mv["opens_chase"] = true


static func _add_stats(
	mv: Dictionary,
	dmg_delta: float = 0.0,
	rad_delta: float = 0.0,
	windup_mult: float = 1.0,
	kbh_delta: float = 0.0,
	hitstun_delta: float = 0.0
) -> void:
	if dmg_delta != 0.0:
		mv["damage"] = maxf(1.5, float(mv.get("damage", 2.0)) + dmg_delta * 0.25)
	if rad_delta != 0.0:
		mv["radius"] = maxf(1.4, float(mv.get("radius", 2.2)) + rad_delta)
	if windup_mult != 1.0:
		mv["windup"] = clampf(float(mv.get("windup", 0.09)) * windup_mult, 0.045, 0.26)
	if kbh_delta != 0.0:
		mv["kb_horiz"] = maxf(0.4, float(mv.get("kb_horiz", 1.2)) + kbh_delta)
	if hitstun_delta != 0.0:
		mv["hitstun"] = clampf(float(mv.get("hitstun", 0.38)) + hitstun_delta, 0.24, 1.15)


static func _apply_slot_labels(
	mv: Dictionary,
	slot_kind: String,
	step: int,
	c_labels: Array[String],
	x_labels: Array[String],
	dc_label: String,
	dx_label: String,
	ac_label: String,
	ax_label: String
) -> void:
	match slot_kind:
		"c":
			mv["label"] = _pick_label(c_labels, step)
		"x":
			mv["label"] = _pick_label(x_labels, step)
		"d_c":
			mv["label"] = dc_label
		"d_x":
			mv["label"] = dx_label
		"air_c":
			mv["label"] = ac_label
		"air_x":
			mv["label"] = ax_label


static func _pick_proj_kind(acc_id: int) -> int:
	# Maps CombatProjectile.ProjKind ints without creating circular preloads (matches projectile.gd enum order):
	# 0=ESPER_WAVE, 1=SPY_KUNAI, 2=CYBER_WAVE, 5=SONIC_WAVE, 6=FIRE_BALL, 7=SHURIKEN, 8=LIGHT_BOLT, 9=ICE_SPEAR, 10=TORNADO_MINI
	match acc_id:
		CSD.AccessoryId.FLAME_GAUNTLET, CSD.AccessoryId.ADMIRAL_MAGMA, CSD.AccessoryId.OP_KAIDO:
			return 6
		CSD.AccessoryId.NARUTO_ITACHI, CSD.AccessoryId.LOL_ZED:
			return 7
		CSD.AccessoryId.ADMIRAL_LIGHT, CSD.AccessoryId.LOL_LUX, CSD.AccessoryId.LIGHTNING_CLAW:
			return 8
		CSD.AccessoryId.ADMIRAL_ICE:
			return 9
		CSD.AccessoryId.LOL_YASUO, CSD.AccessoryId.WIND_KATANA:
			return 10
		CSD.AccessoryId.CYBER_BLADE, CSD.AccessoryId.OP_SHANKS, CSD.AccessoryId.OP_LAW:
			return 2
		CSD.AccessoryId.LOL_LEESIN:
			return 5
		_:
			return 0


static func _pick_c_lunge(acc_id: int, step: int, is_awakened: bool) -> float:
	var base_lunge := 6.6
	match acc_id:
		CSD.AccessoryId.ADMIRAL_LIGHT, CSD.AccessoryId.CYBER_BLADE, CSD.AccessoryId.LOL_ZED, CSD.AccessoryId.LIGHTNING_CLAW:
			base_lunge = 11.8 if step >= 3 else (9.6 if step >= 1 else 8.2)
		CSD.AccessoryId.LOL_LEESIN, CSD.AccessoryId.LOL_YASUO, CSD.AccessoryId.WIND_KATANA, CSD.AccessoryId.OP_SHANKS:
			base_lunge = 11.2 if step >= 3 else (9.0 if step >= 1 else 7.6)
		CSD.AccessoryId.LOL_LUX:
			base_lunge = 4.8 if (step == 0 or step == 2) else (8.4 if step >= 3 else 6.2)
		CSD.AccessoryId.GRAVITY_HAMMER, CSD.AccessoryId.ADMIRAL_MAGMA:
			base_lunge = 8.6 if step >= 3 else 5.8
		CSD.AccessoryId.OP_KAIDO:
			base_lunge = 10.6 if (is_awakened or step >= 3) else 6.8
		_:
			base_lunge = 9.8 if step >= 3 else (7.8 if step >= 1 else 6.6)
	return snappedf(base_lunge * 0.72, 0.05)


static func customize_move(
	base_move: Dictionary,
	acc_id: int,
	slot_kind: String,
	step: int,
	is_awakened: bool,
	awakening_stage: int,
	acc_col: Color
) -> Dictionary:
	var mv: Dictionary = base_move.duplicate()
	mv["gains_mp"] = true
	mv["fx_color"] = acc_col
	mv["acc_slot_kind"] = slot_kind
	mv["acc_step"] = step
	mv["is_awakened_move"] = is_awakened
	mv["awakening_stage"] = awakening_stage
	mv["proj_kind"] = _pick_proj_kind(acc_id)
	if slot_kind == "c":
		mv["lunge_speed"] = _pick_c_lunge(acc_id, step, is_awakened)

	var is_c: bool = (slot_kind == "c")
	var is_x: bool = (slot_kind == "x")
	var is_dc: bool = (slot_kind == "d_c")
	var is_dx: bool = (slot_kind == "d_x")
	var is_ac: bool = (slot_kind == "air_c")
	var is_ax: bool = (slot_kind == "air_x")

	match acc_id:
		CSD.AccessoryId.OP_KAIDO:
			if is_awakened and awakening_stage >= 2:
				# Stage 2: Azure Dragon Hybrid (인수형 카이도)
				mv["fx_color"] = Color(0.56, 0.30, 1.0)
				mv["acc_vfx_tag"] = "drake_hybrid_strike"
				_apply_slot_labels(
					mv, slot_kind, step,
					["뇌명 팔재계 연격 1타", "패왕색 2연타!", "인수형 뇌명 회전타!", "패왕색 분쇄격!", "뇌명 팔재계 피니시!"],
					["화룡 어퍼!", "인수형 대위덕 강타!"],
					"인수형 뇌명 일섬!",
					"라그나로크 대시 강타!",
					"인수형 공중 뇌명격",
					"인수형 라그나로크 강하!"
				)
				_add_stats(mv, 2.4, 0.52, 0.94, 0.0, 0.08)
				if is_c and step == 1:
					_apply_multi_hit(mv, 2, 1.2)
				elif is_c and step == 4:
					mv["causes_bounce"] = true
					mv["bounce_vy"] = 8.5
				elif is_x:
					_tune_launcher(mv, 10.5, 0.96)
					if step >= 1:
						mv["breaks_guard"] = true
				elif is_dx:
					_add_stats(mv, 1.2, 0.20, 1.0, 3.2)
					mv["breaks_guard"] = true
				elif is_ax:
					_add_stats(mv, 1.5, 0.30)
			elif is_awakened:
				# Stage 1: Full Azure Dragon (청룡 카이도)
				mv["fx_color"] = Color(0.16, 0.90, 1.0)
				mv["acc_vfx_tag"] = "drake_dragon_claw"
				_apply_slot_labels(
					mv, slot_kind, step,
					["청룡 발톱 베기", "청룡 화염구 연사!", "청룡 쌍발톱 2연타!", "청룡 꼬리 강타!", "청룡 포효 파쇄!"],
					["청룡 꼬리 올려치기!", "청룡 용아 천격!"],
					"염운 돌진 물기!",
					"청룡 염운 충돌!",
					"공중 청룡 화염구!",
					"청룡 강하 낙뢰!"
				)
				_add_stats(mv, 2.2, 0.65, 1.0, 0.0, 0.08)
				if is_c and step == 1:
					mv["spawns_projectile"] = true
				elif is_c and step == 2:
					_apply_multi_hit(mv, 2, 1.4)
				elif is_c and step == 4:
					mv["causes_bounce"] = true
					mv["bounce_vy"] = 8.4
				elif is_x:
					_tune_launcher(mv, 10.2, 1.0)
					_add_stats(mv, 0.8, 0.15)
				elif is_dc:
					_add_stats(mv, 0.6, 0.22)
				elif is_dx:
					_add_stats(mv, 1.0, 0.25, 1.0, 2.8)
				elif is_ac:
					mv["spawns_projectile"] = true
				elif is_ax:
					_add_stats(mv, 1.2, 0.32)
			else:
				# Base Kaido: slow heavy 2-handed kanabo 3-hit focus + tight 2.15~2.35m reach + c2 kneel + 0.11s hitstop!
				mv["fx_color"] = Color(0.62, 0.22, 0.96)
				mv["acc_vfx_tag"] = "drake_thunder_strike"
				_apply_slot_labels(
					mv, slot_kind, step,
					["팔재계 철봉 1타", "팔재계 복부 강타!", "뇌명 내리찍기!", "패기 횡타 후리기!", "대위덕 팔재계 강타!"],
					["뇌명 철봉 강타!", "대위덕 어퍼!"],
					"뇌명 철봉 돌진타",
					"대위덕 철봉 올려치기!",
					"공중 철봉 내려치기",
					"뇌명 철봉 낙하!"
				)
				_add_stats(mv, 1.5, 0.0, 1.24, 0.0, 0.06)
				mv["hitstop_bonus"] = 0.024
				mv["melee_reach"] = 2.06 if (step >= 4 or is_x or is_dx) else (1.98 if step >= 2 else 1.88)
				mv["melee_width"] = 0.66
				mv["melee_arc_dot"] = 0.25
				if is_c and step == 1:
					mv["hits"] = 1
					mv["fighter_hit_reaction"] = "kneel"
					mv["kneel_stagger"] = true
					mv["kb_horiz"] = 0.35
					mv["hitstun"] = 0.78
				elif is_c and step == 2:
					_apply_multi_hit(mv, 2, 0.0)
					mv["damage"] = 1.6
				elif is_c and step == 3:
					_add_stats(mv, 0.8, 0.0, 1.0, 0.0, 0.06)
				elif is_c and step == 4:
					mv["causes_bounce"] = true
					mv["bounce_vy"] = 8.2
				elif is_x and step >= 1:
					_tune_launcher(mv, 8.8, 0.88)
				elif is_dx:
					_tune_launcher(mv, 8.8, 0.92)
			mv["hitstop_bonus"] = 0.022 if (not is_c or step >= 1) else 0.014
			if is_awakened and awakening_stage == 1:
				mv["melee_reach"] = 2.48
				mv["melee_width"] = 0.82
				mv["melee_arc_dot"] = 0.20
			else:
				mv["melee_reach"] = float(mv.get("melee_reach", 1.98))
				mv["melee_width"] = float(mv.get("melee_width", 0.66))
				mv["melee_arc_dot"] = float(mv.get("melee_arc_dot", 0.25))

		CSD.AccessoryId.LOL_LEESIN:
			if is_awakened:
				# Legendary Skin: Storm Dragon Lee Sin (폭풍용 리 신)
				mv["fx_color"] = Color(0.32, 0.86, 1.0)
				mv["acc_vfx_tag"] = "storm_dragon_leesin"
				_apply_slot_labels(
					mv, slot_kind, step,
					["폭풍용 뇌전권", "폭풍 돌려차기", "폭풍 하단 쓸기!", "뇌룡 선풍각!", "폭풍용 천뢰격!"],
					["뇌룡 무쇠 장타!", "천둥 승룡각!"],
					"뇌전 음파 대시타!",
					"폭풍용 승룡 올려차기!",
					"공중 뇌전 연환각",
					"폭풍용 낙뢰 강하!"
				)
				_add_stats(mv, 1.6, 0.0, 0.80)
				if is_c and step == 1:
					_apply_multi_hit(mv, 2, 0.0)
				elif is_c and step == 2:
					mv["hits"] = 1
					mv["fighter_hit_reaction"] = "kneel"
					mv["kneel_stagger"] = true
					mv["kb_horiz"] = 0.50
					mv["hitstun"] = 0.78
				elif is_c and step == 3:
					_apply_multi_hit(mv, 2, 0.0)
				elif is_c and step == 4:
					mv["opens_chase"] = true
					mv["causes_bounce"] = true
					mv["bounce_vy"] = 8.2
					mv["kb_horiz"] = 13.5
				elif is_x:
					_tune_launcher(mv, 9.6, 0.86)
				elif is_dc:
					_add_stats(mv, 0.6, 0.0, 0.90)
				elif is_dx:
					_tune_launcher(mv, 9.8, 0.94)
					mv["opens_chase"] = true
				elif is_ac:
					_apply_multi_hit(mv, 2, 0.0)
			else:
				mv["fx_color"] = Color(1.0, 0.56, 0.16)
				mv["acc_vfx_tag"] = "leesin_strike"
				_apply_slot_labels(
					mv, slot_kind, step,
					["질풍 장타 1타", "고속 돌려차기", "하단 쓸기 (무릎 꿇기)!", "선풍 회오리 킥!", "용의 일격 피니시!"],
					["무쇠 장타!", "용의 승룡각!"],
					"음파 대시타!",
					"승룡 올려차기!",
					"공중 공명 발차기",
					"폭풍 강하 급습각!"
				)
				_add_stats(mv, 2.25, 0.0, 0.94)
				if is_c and (step == 1 or step == 3):
					_apply_multi_hit(mv, 2, 0.0)
				elif is_c and step == 2:
					mv["hits"] = 1
					mv["fighter_hit_reaction"] = "kneel"
					mv["kneel_stagger"] = true
					mv["kb_horiz"] = 0.35
					mv["hitstun"] = 0.76
				elif is_c and step == 4:
					mv["opens_chase"] = true
					mv["causes_bounce"] = true
					mv["bounce_vy"] = 7.9
					mv["kb_horiz"] = 6.2
				elif is_x and step == 0:
					_tune_launcher(mv, 8.8, 0.82)
				elif is_dx:
					_tune_launcher(mv, 8.8, 0.92)
					mv["opens_chase"] = true
			mv["melee_reach"] = 1.82 if (step >= 4 or is_x or is_dx) else (1.72 if step >= 2 else 1.62)
			mv["melee_width"] = 0.56
			mv["melee_arc_dot"] = 0.28
			mv["radius"] = minf(float(mv.get("radius", 1.85)), 1.85)
			if is_c and step <= 1:
				mv["step_in_impulse"] = maxf(float(mv.get("step_in_impulse", 7.0)), 10.5)

		CSD.AccessoryId.LOL_YASUO:
			if is_awakened:
				# Legendary Skin: Nightbringer Yasuo (어둠의 인도자 야스오)
				mv["fx_color"] = Color(1.0, 0.30, 0.08)
				mv["acc_vfx_tag"] = "nightbringer_yasuo"
				_apply_slot_labels(
					mv, slot_kind, step,
					["흑염 강철참", "용암 질풍 2연참!", "어둠의 화염 회오리!", "혼돈의 화염 회오리!", "어둠의 인도자 일섬!"],
					["악마 올려베기!", "흑염 지옥참!"],
					"흑염 질풍 대시참!",
					"용암 인도자 돌진참!",
					"공중 어둠의 화염참",
					"혼돈의 유성 강하참!"
				)
				_add_stats(mv, 2.0, 0.40, 0.88)
				if is_c and step == 0:
					_add_stats(mv, 0.4, 0.25, 0.86)
				elif is_c and step == 1:
					_apply_multi_hit(mv, 2, 1.2)
				elif is_c and (step == 2 or step == 3):
					mv["spawns_projectile"] = true
					if step == 3:
						mv["opens_chase"] = true
				elif is_c and step == 4:
					mv["causes_bounce"] = true
					mv["bounce_vy"] = 8.4
				elif is_x:
					_tune_launcher(mv, 10.6, 0.90)
				elif is_dc:
					_apply_multi_hit(mv, 2, 0.8)
				elif is_dx:
					_tune_launcher(mv, 8.5, 0.86)
					_add_stats(mv, 0.8, 0.22, 1.0, 2.4)
					mv["causes_bounce"] = true
					mv["bounce_vy"] = 8.4
				elif is_ac:
					mv["spawns_projectile"] = true
			else:
				mv["fx_color"] = Color(0.24, 0.90, 1.0)
				mv["acc_vfx_tag"] = "yasuo_wind"
				_apply_slot_labels(
					mv, slot_kind, step,
					["강철 찌르기 Q1", "질풍 가로베기 Q2", "강철 폭풍 회오리!", "질풍 회오리 연참!", "바람의 검 피니시!"],
					["풍신 올려베기!", "질풍 반월참!"],
					"질풍검 대시베기",
					"질풍검 회오리 돌진!",
					"공중 질풍 베기",
					"최후의 낙하참!"
				)
				_add_stats(mv, 0.8, 0.28, 0.90)
				if is_c and step == 0:
					_add_stats(mv, 0.3, 0.22, 0.88)
				elif is_c and step == 1:
					_apply_multi_hit(mv, 2, 0.6)
				elif is_c and (step == 2 or step == 3):
					mv["spawns_projectile"] = true
					if step == 3:
						mv["opens_chase"] = true
				elif is_c and step == 4:
					mv["causes_bounce"] = true
					mv["bounce_vy"] = 8.1
				elif is_x:
					_tune_launcher(mv, 10.6, 0.88)
				elif is_dc:
					_add_stats(mv, 0.4, 0.22, 0.94)
				elif is_dx:
					_tune_launcher(mv, 8.3, 0.82)
					mv["causes_bounce"] = true
					mv["bounce_vy"] = 8.3

		CSD.AccessoryId.LOL_ZED:
			if is_awakened:
				# Legendary Skin: Galaxy Slayer Zed (은하계 학살자 제드)
				mv["fx_color"] = Color(0.68, 0.24, 1.0)
				mv["acc_vfx_tag"] = "galaxy_zed"
				_apply_slot_labels(
					mv, slot_kind, step,
					["코스믹 쌍단검 1타", "성운 회전 2연참!", "코스믹 그림자 교차 스텝!", "은하 쌍검 2연참!", "성운 소멸 일섬!"],
					["은하 차원 횡베기!", "블랙홀 올려베기!"],
					"성운 차원 대시참!",
					"은하계 올려베기!",
					"공중 성운 쌍검참!",
					"코스믹 차원 강하!"
				)
				_add_stats(mv, 1.8, 0.0, 0.82)
				if is_c and (step == 0 or step == 1):
					_apply_multi_hit(mv, 2, 0.0)
				elif is_c and step == 2:
					mv["spawns_projectile"] = false
					mv["zed_c3_shadow_step"] = true
				elif is_c and step == 4:
					mv["causes_bounce"] = true
					mv["bounce_vy"] = 8.2
				elif is_x:
					_tune_launcher(mv, 9.4, 0.84)
				elif is_dc:
					_apply_multi_hit(mv, 2, 0.0)
				elif is_dx:
					_tune_launcher(mv, 9.6, 0.94)
			else:
				mv["fx_color"] = Color(0.92, 0.14, 0.46)
				mv["acc_vfx_tag"] = "zed_shadow"
				_apply_slot_labels(
					mv, slot_kind, step,
					["쌍수 암살검 1타", "고속 쌍검 2연참!", "그림자 교차 스텝!", "그림자 X자 참격!", "그림자 처형 베기!"],
					["그림자 급소 베기!", "암살자 올려베기!"],
					"그림자 베기 돌진",
					"살아있는 그림자 띄우기!",
					"공중 쌍검 참격!",
					"그림자 급습 낙하!"
				)
				_add_stats(mv, 2.15, 0.0, 0.95)
				if is_c and step == 1:
					_apply_multi_hit(mv, 2, 0.0)
				elif is_c and step == 2:
					mv["spawns_projectile"] = false
					mv["zed_c3_shadow_step"] = true
				elif is_c and step == 4:
					mv["causes_bounce"] = true
					mv["bounce_vy"] = 7.9
				elif is_x and step == 0:
					_tune_launcher(mv, 8.6, 0.80)
				elif is_dc:
					_apply_multi_hit(mv, 2, 0.0)
				elif is_dx:
					_tune_launcher(mv, 8.8, 0.92)
			mv["spawns_projectile"] = false
			mv["melee_reach"] = 1.88 if (step >= 3 or is_x or is_dx) else (1.78 if step >= 1 else 1.68)
			mv["melee_width"] = 0.58
			mv["melee_arc_dot"] = 0.25
			mv["radius"] = minf(float(mv.get("radius", 1.9)), 1.90)
			if is_c and step <= 1:
				mv["step_in_impulse"] = maxf(float(mv.get("step_in_impulse", 7.0)), 10.5)

		CSD.AccessoryId.LOL_LUX:
			if is_awakened:
				# Legendary Skin: Cosmic / Elementalist Lux (우주 · 원소술사 럭스)
				mv["fx_color"] = Color(1.0, 0.90, 0.62)
				mv["acc_vfx_tag"] = "cosmic_lux"
				_apply_slot_labels(
					mv, slot_kind, step,
					["성운 마탄!", "천체 빛줄기!", "성운 연쇄 마탄!", "프리즘 별폭발!", "우주 섬광 피니시!"],
					["천체 광휘 올려치기!", "프리즘 별폭발 강타!"],
					"성운 광속 대시!",
					"천체 프리즘 충돌!",
					"공중 성운 마탄!",
					"우주 유성 폭발 강하!"
				)
				_add_stats(mv, 1.8, 0.44, 0.92)
				if is_c and (step == 0 or step == 2 or step == 4):
					mv["spawns_projectile"] = true
					if step == 4:
						mv["causes_bounce"] = true
						mv["bounce_vy"] = 8.1
				elif is_c and step == 3:
					_apply_multi_hit(mv, 2, 1.0)
					mv["opens_chase"] = true
				elif is_x:
					_tune_launcher(mv, 9.5, 0.86)
				elif is_dc:
					mv["spawns_projectile"] = true
				elif is_dx:
					_add_stats(mv, 1.0, 0.24, 1.0, 2.8)
				elif is_ac:
					mv["spawns_projectile"] = true
			else:
				mv["fx_color"] = Color(1.0, 0.92, 0.36)
				mv["acc_vfx_tag"] = "lux_bolt"
				_apply_slot_labels(
					mv, slot_kind, step,
					["별빛 마탄 1타", "프리즘 지팡이", "별빛 마탄 연사!", "광채 휘두르기!", "프리즘 섬광 폭발!"],
					["광휘 올려치기!", "프리즘 광선 강타!"],
					"광채 지팡이 돌진",
					"빛의 속박 대시타!",
					"공중 별빛 마탄!",
					"광휘의 낙하 폭발!"
				)
				_add_stats(mv, 0.6, 0.28, 0.94)
				if is_c and (step == 0 or step == 2 or step == 4):
					mv["spawns_projectile"] = true
					if step == 4:
						mv["causes_bounce"] = true
						mv["bounce_vy"] = 7.9
				elif is_c and step == 3:
					mv["opens_chase"] = true
				elif is_x:
					_tune_launcher(mv, 8.6, 0.78)
				elif is_ac:
					mv["spawns_projectile"] = true

		CSD.AccessoryId.RUBBER_FIST:
			if is_awakened:
				mv["fx_color"] = Color(0.98, 0.99, 1.0)
				mv["acc_vfx_tag"] = "gear5_punch"
				_apply_slot_labels(
					mv, slot_kind, step,
					["기어5 하얀 피스톨", "하얀 고무 채찍!", "하얀 배틀 액스 (무릎 꿇기)!", "하얀 제트 개틀링!", "니카 자이언트 바주카!"],
					["기어3·5 자이언트 횡타!", "하얀 자이언트 어퍼!"],
					"기어5 하얀 제트 피스톨!",
					"태양신 자이언트 올려치기!",
					"공중 하얀 채찍 킥",
					"기어5 자이언트 풋 스탬프!"
				)
				_add_stats(mv, 2.0, 0.0, 0.90)
				if is_c and step == 2:
					mv["hits"] = 1
					mv["fighter_hit_reaction"] = "kneel"
					mv["kneel_stagger"] = true
					mv["kb_horiz"] = 0.52
					mv["hitstun"] = 0.80
				elif is_c and step == 3:
					_apply_multi_hit(mv, 3, 0.0)
				elif is_c and step == 4:
					mv["causes_bounce"] = true
					mv["bounce_vy"] = 8.5
				elif is_x:
					_tune_launcher(mv, 9.8, 0.88)
					if step >= 1:
						mv["breaks_guard"] = true
				elif is_dx:
					_tune_launcher(mv, 9.8, 0.94)
					mv["breaks_guard"] = true
			else:
				mv["fx_color"] = Color(1.0, 0.30, 0.24)
				mv["acc_vfx_tag"] = "rubber_stretch"
				_apply_slot_labels(
					mv, slot_kind, step,
					["고무고무 피스톨 1타", "고무고무 채찍 후리기", "고무고무 도끼 (무릎 꿇기)!", "고무고무 제트 개틀링!", "기어3 고무 바주카!"],
					["기어3 거인 횡펀치!", "기어3 자이언트 어퍼!"],
					"기어2 제트 피스톨!",
					"고무 로켓 어퍼!",
					"공중 고무 채찍 킥",
					"기어3 거인 도끼 낙하!"
				)
				_add_stats(mv, -1.05, 0.0, 1.16)
				if is_c and step == 1:
					_add_stats(mv, 0.0, 0.0)
				elif is_c and step == 2:
					mv["hits"] = 1
					mv["fighter_hit_reaction"] = "kneel"
					mv["kneel_stagger"] = true
					mv["kb_horiz"] = 0.50
					mv["hitstun"] = 0.76
				elif is_c and step == 3:
					_apply_multi_hit(mv, 3, 0.0)
				elif is_c and step == 4:
					mv["causes_bounce"] = true
					mv["bounce_vy"] = 8.3
				elif is_x and step == 0:
					_tune_launcher(mv, 9.2, 0.78)
				elif is_dx:
					_tune_launcher(mv, 9.6, 0.92)
			mv["hitbox_shape"] = "line_stretch"
			if is_c:
				var stretch_table := [2.80, 3.05, 3.30, 3.20, 3.55]
				var limb_table := ["right_arm", "left_arm", "right_leg", "both_arms", "both_arms"]
				var wid_table := [0.54, 0.58, 0.62, 0.66, 0.70]
				var ci := clampi(step, 0, 4)
				mv["melee_reach"] = stretch_table[ci]
				mv["melee_line_width"] = wid_table[ci]
				mv["rubber_limb"] = limb_table[ci]
				mv["gear2_steam"] = (ci >= 3)
				mv["gear3_inflate"] = (ci >= 4)
				mv["recovery"] = float(mv.get("recovery", 0.24)) + 0.045
			elif is_x:
				mv["melee_reach"] = 3.55 if step >= 2 else (3.25 if step == 1 else 3.05)
				mv["melee_line_width"] = 0.70
				mv["rubber_limb"] = "both_arms" if step >= 2 else "right_arm"
				mv["gear3_inflate"] = true
				mv["gear2_steam"] = false
				mv["recovery"] = float(mv.get("recovery", 0.28)) + 0.050
			elif is_dc:
				mv["melee_reach"] = 3.10
				mv["melee_line_width"] = 0.62
				mv["rubber_limb"] = "right_arm"
				mv["gear2_steam"] = true
				mv["gear3_inflate"] = false
			elif is_dx:
				mv["melee_reach"] = 3.40
				mv["melee_line_width"] = 0.68
				mv["rubber_limb"] = "both_arms"
				mv["gear2_steam"] = true
				mv["gear3_inflate"] = false
			elif is_ac:
				mv["melee_reach"] = 2.85
				mv["melee_line_width"] = 0.65
				mv["rubber_limb"] = "right_leg"
			elif is_ax:
				mv["melee_reach"] = 3.25
				mv["melee_line_width"] = 0.72
				mv["rubber_limb"] = "right_leg"
				mv["gear3_inflate"] = true

		CSD.AccessoryId.WIND_KATANA:
			if is_awakened:
				mv["fx_color"] = Color(0.46, 0.18, 0.96)
				mv["acc_vfx_tag"] = "ronin_tempest"
				_apply_slot_labels(
					mv, slot_kind, step,
					["아수라 9검 일섬", "아수라 귀기 2연참!", "아수라 9검 난무!", "아수라 마구섬!", "아수라 발검 망자희!"],
					["아수라 귀기 올려베기!", "아수라 9검 파쇄!"],
					"아수라 9검 고속 돌진!",
					"아수라 패왕 일섬!",
					"공중 아수라 9검 참격",
					"아수라 귀기 강하참!"
				)
				_add_stats(mv, 2.0, 0.44, 0.90)
				if is_c and (step == 1 or step == 2):
					_apply_multi_hit(mv, 2, 1.2)
				elif is_c and step == 3:
					mv["opens_chase"] = true
				elif is_c and step == 4:
					mv["causes_bounce"] = true
					mv["bounce_vy"] = 8.3
				elif is_x:
					_tune_launcher(mv, 10.2, 0.90)
				elif is_dc or is_ac:
					_apply_multi_hit(mv, 2, 0.8)
				elif is_dx:
					_add_stats(mv, 1.0, 0.20, 1.0, 3.2)
					mv["breaks_guard"] = true
			else:
				mv["fx_color"] = Color(0.24, 0.95, 0.56)
				mv["acc_vfx_tag"] = "ronin_triple"
				_apply_slot_labels(
					mv, slot_kind, step,
					["삼도류 · 귀참 1타", "삼도류 · 쌍검 2연참!", "삼도류 · 호랑이 3검!", "삼도류 · 흑승 대용권!", "삼도류 · 일대삼천!"],
					["삼도류 · 용권 올려베기!", "삼도류 · 연옥 귀참!"],
					"삼도류 · 사자 노래 돌진",
					"삼도류 · 호랑이 돌진참!",
					"공중 삼도류 X자 베기",
					"삼도류 · 낙하 귀참!"
				)
				_add_stats(mv, 0.8, 0.28, 0.94)
				if is_c and (step == 1 or step == 2):
					_apply_multi_hit(mv, 2, 0.7)
				elif is_c and step == 3:
					mv["opens_chase"] = true
				elif is_c and step == 4:
					mv["causes_bounce"] = true
					mv["bounce_vy"] = 8.1
				elif is_x:
					_tune_launcher(mv, 10.2 if step >= 1 else 8.8, 0.88 if step >= 1 else 0.78)
				elif is_dc or is_ac:
					_apply_multi_hit(mv, 2, 0.4)

		CSD.AccessoryId.FLAME_GAUNTLET:
			if is_awakened:
				mv["fx_color"] = Color(1.0, 0.24, 0.04)
				mv["acc_vfx_tag"] = "ace_emperor"
				_apply_slot_labels(
					mv, slot_kind, step,
					["대염제 불새권", "염제 2연 불꽃타!", "대염제 불새 사격!", "신화 불꽃 연격!", "대염제 태양 폭발!"],
					["대염제 불새 어퍼!", "염계 화주 강타!"],
					"불새 화염 돌진!",
					"대염제 화권 폭주!",
					"공중 불새 화탄!",
					"대염제 유성 강하!"
				)
				_add_stats(mv, 2.0, 0.35, 0.94)
				if is_c and step == 1:
					_apply_multi_hit(mv, 2, 1.0)
				elif is_c and step == 2:
					mv["spawns_projectile"] = true
				elif is_x:
					_tune_launcher(mv, 9.6, 0.86)
				elif is_dc:
					_apply_multi_hit(mv, 2, 0.8)
				elif is_dx:
					_add_stats(mv, 1.0, 0.22, 1.0, 3.2)
				elif is_ac:
					mv["spawns_projectile"] = true
			else:
				mv["fx_color"] = Color(1.0, 0.44, 0.10)
				mv["acc_vfx_tag"] = "flame_punch"
				_apply_slot_labels(
					mv, slot_kind, step,
					["화권 1타", "불꽃 훅 연타", "화총 불꽃 사격!", "이글 블로우 연격!", "화권 폭발 피니시!"],
					["화염 어퍼컷!", "화달마 강타!"],
					"화권 불꽃 대시",
					"화염 추진 강타!",
					"공중 화총 연사!",
					"불기둥 강하 타격!"
				)
				_add_stats(mv, 0.8, 0.18, 0.94)
				if is_c and step == 2:
					mv["spawns_projectile"] = true
				elif is_c and step == 3:
					_apply_multi_hit(mv, 2, 0.7)
				elif is_c and step == 4:
					mv["causes_bounce"] = true
					mv["bounce_vy"] = 8.0
				elif is_x and step == 0:
					_tune_launcher(mv, 8.8, 0.78)
				elif is_ac:
					mv["spawns_projectile"] = true
				elif is_dx:
					_add_stats(mv, 0.6, 0.15, 1.0, 2.4)

		CSD.AccessoryId.OP_SHANKS:
			if is_awakened:
				mv["fx_color"] = Color(1.0, 0.08, 0.22)
				mv["acc_vfx_tag"] = "shanks_emperor"
				_apply_slot_labels(
					mv, slot_kind, step,
					["패왕색 발도 일섬", "적패 고속 2연참!", "패왕색 위압 (무릎 꿇기)!", "그리폰 가로 절단!", "황제 일격 피니시!"],
					["패왕색 발도 횡참!", "패왕색 올려베기!"],
					"적패 발도 대시참!",
					"신피 올려베기!",
					"공중 적패 검기!",
					"패왕색 뇌명 강하참!"
				)
				_add_stats(mv, 2.3, 0.0, 0.90, 0.0, 0.08)
				if is_c and step == 1:
					_apply_multi_hit(mv, 2, 0.0)
				elif is_c and step == 2:
					mv["spawns_projectile"] = false
					mv["fighter_hit_reaction"] = "kneel"
					mv["kneel_stagger"] = true
					mv["kb_horiz"] = 0.45
					mv["hitstun"] = 0.80
				elif is_c and step == 3:
					_add_stats(mv, 1.0, 0.0, 1.0, 0.0, 0.06)
				elif is_c and step == 4:
					mv["causes_bounce"] = true
					mv["bounce_vy"] = 8.3
					mv["breaks_guard"] = true
				elif is_x:
					_tune_launcher(mv, 9.8, 0.88)
					if step >= 1:
						mv["breaks_guard"] = true
				elif is_dc:
					_apply_multi_hit(mv, 2, 0.0)
				elif is_dx:
					_tune_launcher(mv, 9.8, 0.94)
					mv["breaks_guard"] = true
			else:
				mv["fx_color"] = Color(0.96, 0.14, 0.26)
				mv["acc_vfx_tag"] = "shanks_haki"
				_apply_slot_labels(
					mv, slot_kind, step,
					["그리폰 발도 베기", "적패 고속 2연참!", "패왕색 위압 (무릎 꿇기)!", "그리폰 납도 일섬!", "적패 패왕 강타!"],
					["패왕색 횡베기!", "패왕색 올려베기!"],
					"그리폰 발도 대시참",
					"적패 올려베기!",
					"공중 그리폰 패기참",
					"패왕색 천격 강하!"
				)
				_add_stats(mv, 1.2, 0.0, 0.92, 0.0, 0.05)
				if is_c and step == 1:
					_apply_multi_hit(mv, 2, 0.0)
				elif is_c and step == 2:
					mv["fighter_hit_reaction"] = "kneel"
					mv["kneel_stagger"] = true
					mv["kb_horiz"] = 0.45
					mv["hitstun"] = 0.78
				elif is_c and step == 3:
					_add_stats(mv, 0.7, 0.0, 1.0, 0.0, 0.05)
				elif is_c and step == 4:
					mv["causes_bounce"] = true
					mv["bounce_vy"] = 8.1
				elif is_x:
					_tune_launcher(mv, 9.4, 0.82)
				elif is_dx:
					_tune_launcher(mv, 9.6, 0.92)
			mv["melee_reach"] = 2.30 if (step >= 4 or is_x or is_dx) else (2.22 if step >= 2 else 2.10)
			mv["melee_width"] = 0.76
			mv["melee_arc_dot"] = 0.16
			mv["radius"] = minf(float(mv.get("radius", 2.2)), 2.25)

		CSD.AccessoryId.OP_LAW:
			if is_awakened:
				mv["fx_color"] = Color(0.18, 1.0, 0.78)
				mv["acc_vfx_tag"] = "law_kroom"
				_apply_slot_labels(
					mv, slot_kind, step,
					["키코쿠 외과 찌르기", "카운터 쇼크 (무릎 꿇기)!", "K-ROOM 외과 절개!", "K-ROOM 장리치 참격!", "아네스시어 폭발참!"],
					["K-ROOM 앰퓨테이트 절단!", "쇼크 윌리 올려치기!"],
					"K-ROOM 아네스시어 찌르기!",
					"K-ROOM 충격 올려치기!",
					"공중 K-ROOM 공간 절단",
					"K-ROOM 외과 충격 강하!"
				)
				_add_stats(mv, 2.0, 0.0, 0.90)
				if is_c and step == 1:
					mv["hits"] = 1
					mv["fighter_hit_reaction"] = "kneel"
					mv["kneel_stagger"] = true
					mv["kb_horiz"] = 0.50
					mv["hitstun"] = 0.78
				elif is_c and step == 2:
					mv["spawns_projectile"] = false
					_apply_multi_hit(mv, 2, 0.0)
				elif is_c and step == 4:
					mv["causes_bounce"] = true
					mv["bounce_vy"] = 8.2
				elif is_x:
					_tune_launcher(mv, 9.6, 0.88)
					if step >= 1:
						mv["breaks_guard"] = true
				elif is_dc:
					_add_stats(mv, 0.6, 0.0)
				elif is_dx:
					_tune_launcher(mv, 9.8, 0.94)
			else:
				mv["fx_color"] = Color(0.22, 0.92, 1.0)
				mv["acc_vfx_tag"] = "law_room"
				_apply_slot_labels(
					mv, slot_kind, step,
					["키코쿠 정밀 찌르기", "카운터 쇼크 (무릎 꿇기)!", "대각 외과 절개!", "키코쿠 회전 참격!", "라디오 나이프 피니시!"],
					["ROOM 앰퓨테이트!", "ROOM 택트 올려치기!"],
					"샴블즈 정밀 찌르기",
					"인젝션 올려치기!",
					"공중 키코쿠 절단 베기",
					"ROOM 메스 강하 절단!"
				)
				_add_stats(mv, 0.8, 0.0, 0.92)
				if is_c and step == 1:
					mv["fighter_hit_reaction"] = "kneel"
					mv["kneel_stagger"] = true
					mv["kb_horiz"] = 0.50
					mv["hitstun"] = 0.76
				elif is_c and step == 2:
					_apply_multi_hit(mv, 2, 0.0)
				elif is_c and step == 3:
					mv["opens_chase"] = true
				elif is_c and step == 4:
					mv["causes_bounce"] = true
					mv["bounce_vy"] = 8.0
				elif is_x and step == 0:
					_tune_launcher(mv, 9.2, 0.80)
				elif is_dc:
					_add_stats(mv, 0.4, 0.0)
				elif is_dx:
					_tune_launcher(mv, 9.6, 0.92)
			mv["spawns_projectile"] = false
			mv["melee_reach"] = 2.25 if (step >= 4 or is_x or is_dx) else (2.15 if step >= 2 else 2.05)
			mv["melee_width"] = 0.72
			mv["melee_arc_dot"] = 0.16
			mv["radius"] = minf(float(mv.get("radius", 2.15)), 2.20)

		CSD.AccessoryId.ADMIRAL_MAGMA:
			if is_awakened:
				mv["fx_color"] = Color(1.0, 0.16, 0.02)
				mv["acc_vfx_tag"] = "magma_awaken"
				_apply_slot_labels(
					mv, slot_kind, step,
					["대분화 마그마 펀치", "대분화 용암 2연권!", "명구 용암 포격!", "초고온 화산 강타!", "유성 화산 폭발권!"],
					["대분화 화산 어퍼!", "대분화 지각 파쇄!"],
					"대분화 용암 돌격!",
					"대분화 명구 충돌!",
					"공중 유성 용암탄!",
					"대분화 운석 낙하!"
				)
				_add_stats(mv, 2.4, 0.48, 0.95, 0.0, 0.08)
				if is_c and step == 1:
					_apply_multi_hit(mv, 2, 1.2)
				elif is_c and step == 2:
					mv["spawns_projectile"] = true
				elif is_c and step == 4:
					mv["causes_bounce"] = true
					mv["bounce_vy"] = 8.4
					mv["breaks_guard"] = true
				elif is_x:
					_tune_launcher(mv, 9.6, 0.88)
					if step >= 1:
						mv["breaks_guard"] = true
				elif is_dx:
					_add_stats(mv, 1.2, 0.24, 1.0, 3.4)
					mv["breaks_guard"] = true
				elif is_ac:
					mv["spawns_projectile"] = true
			else:
				mv["fx_color"] = Color(1.0, 0.28, 0.04)
				mv["acc_vfx_tag"] = "magma_fist"
				_apply_slot_labels(
					mv, slot_kind, step,
					["용암 철권 1타", "마그마 연타 2타", "화산 분출 강타!", "용암 파쇄권!", "명구 화염 피니시!"],
					["유성 화산 어퍼!", "대분화 철권 강타!"],
					"용암 철권 돌진",
					"명구 마그마 강습!",
					"공중 마그마 펀치",
					"유성 화산 낙하타!"
				)
				_add_stats(mv, 1.4, 0.28, 1.02, 0.0, 0.07)
				if is_c and step == 2:
					mv["spawns_projectile"] = true
				elif is_c and step == 3:
					_add_stats(mv, 0.9, 0.22, 1.0, 0.0, 0.06)
				elif is_c and step == 4:
					mv["causes_bounce"] = true
					mv["bounce_vy"] = 8.2
				elif is_x and step == 0:
					_tune_launcher(mv, 8.8, 0.80)
				elif is_dx:
					_add_stats(mv, 0.8, 0.18, 1.0, 2.6)

		CSD.AccessoryId.ADMIRAL_ICE:
			if is_awakened:
				mv["fx_color"] = Color(0.68, 0.98, 1.0)
				mv["acc_vfx_tag"] = "ice_awaken"
				_apply_slot_labels(
					mv, slot_kind, step,
					["절대영도 빙하참", "빙결 사벨 2연참!", "파르티잔 빙창 사격!", "절대영도 빙하 연격!", "아이스 에이지 폭발!"],
					["절대영도 빙산 올려치기!", "절대영도 빙하 파쇄!"],
					"절대영도 빙검 돌진!",
					"절대영도 페잔트 강습!",
					"공중 빙창 파르티잔!",
					"절대영도 빙하 낙하!"
				)
				_add_stats(mv, 1.8, 0.46, 0.94)
				if is_c and step == 1:
					_apply_multi_hit(mv, 2, 1.0)
				elif is_c and step == 2:
					mv["spawns_projectile"] = true
				elif is_c and step == 4:
					mv["causes_bounce"] = true
					mv["bounce_vy"] = 8.1
				elif is_x:
					_tune_launcher(mv, 9.4, 0.86)
				elif is_dc:
					_apply_multi_hit(mv, 2, 0.8)
				elif is_dx:
					_add_stats(mv, 1.0, 0.22, 1.0, 3.0)
				elif is_ac:
					mv["spawns_projectile"] = true
			else:
				mv["fx_color"] = Color(0.45, 0.94, 1.0)
				mv["acc_vfx_tag"] = "ice_shard"
				_apply_slot_labels(
					mv, slot_kind, step,
					["빙결 철권 1타", "아이스 사벨 2연참!", "빙하 창 파르티잔!", "아이스 블록 타격!", "빙결 충격 피니시!"],
					["프로스트 올려치기!", "아이스 사벨 강타!"],
					"빙판 슬라이드 사벨",
					"빙하 돌진 파쇄!",
					"공중 아이스 사벨",
					"아이스 블록 강하!"
				)
				_add_stats(mv, 0.8, 0.28, 0.96)
				if is_c and step == 1:
					_apply_multi_hit(mv, 2, 0.6)
				elif is_c and step == 2:
					mv["spawns_projectile"] = true
				elif is_c and step == 4:
					mv["causes_bounce"] = true
					mv["bounce_vy"] = 7.9
				elif is_x and step == 0:
					_tune_launcher(mv, 8.6, 0.78)
				elif is_ac:
					mv["spawns_projectile"] = true
				elif is_dx:
					_add_stats(mv, 0.6, 0.16, 1.0, 2.2)

		CSD.AccessoryId.ADMIRAL_LIGHT:
			if is_awakened:
				mv["fx_color"] = Color(1.0, 0.96, 0.45)
				mv["acc_vfx_tag"] = "light_awaken"
				_apply_slot_labels(
					mv, slot_kind, step,
					["팔척경 광속 킥", "천총운검 광속 2연참!", "야사카니 광탄 연사!", "팔척경 섬광 연격!", "빛의 폭발 피니시!"],
					["팔척경 광속 어퍼!", "천총운검 초광속참!"],
					"팔척경 순간이동 킥!",
					"팔척경 초광속 돌진!",
					"공중 야사카니 광탄!",
					"팔척경 광선 강하!"
				)
				_add_stats(mv, 1.9, 0.40, 0.84)
				if is_c and step == 1:
					_apply_multi_hit(mv, 2, 1.0)
				elif is_c and step == 2:
					mv["spawns_projectile"] = true
				elif is_c and step == 4:
					mv["causes_bounce"] = true
					mv["bounce_vy"] = 8.2
				elif is_x:
					_tune_launcher(mv, 9.6, 0.86)
				elif is_dc:
					_apply_multi_hit(mv, 2, 0.8)
				elif is_dx:
					_add_stats(mv, 1.0, 0.22, 0.90, 3.4)
				elif is_ac:
					mv["spawns_projectile"] = true
			else:
				mv["fx_color"] = Color(1.0, 0.90, 0.20)
				mv["acc_vfx_tag"] = "light_kick"
				_apply_slot_labels(
					mv, slot_kind, step,
					["광속 킥 1타", "천총운검 베기", "광선 핑거 빔!", "빛의 섬광 발차기!", "광속 강타 피니시!"],
					["광속 레이저 어퍼!", "천총운검 일섬!"],
					"광속 이동 킥!",
					"빛의 속도 대시킥!",
					"공중 광선 레이저!",
					"광속 유성 킥 강하!"
				)
				_add_stats(mv, 0.7, 0.22, 0.86)
				if is_c and step == 1:
					_apply_multi_hit(mv, 2, 0.5)
				elif is_c and step == 2:
					mv["spawns_projectile"] = true
				elif is_c and step == 4:
					mv["causes_bounce"] = true
					mv["bounce_vy"] = 8.0
				elif is_x and step == 0:
					_tune_launcher(mv, 8.8, 0.78)
				elif is_ac:
					mv["spawns_projectile"] = true
				elif is_dx:
					_add_stats(mv, 0.6, 0.16, 0.94, 2.8)

		CSD.AccessoryId.GRAVITY_HAMMER:
			mv["acc_vfx_tag"] = "gravity_smash"
			if is_awakened:
				mv["fx_color"] = Color(0.86, 0.40, 1.0)
				_apply_slot_labels(
					mv, slot_kind, step,
					["패왕 중력 철퇴", "중력 2연 분쇄!", "초중력 압박 강타!", "중력파 대지 강타!", "패왕 블랙홀 피니시!"],
					["패왕 지축 올려치기!", "초중력 가드 브레이커!"],
					"초중력 철퇴 돌진!",
					"패왕 초중력 대시 해머!",
					"공중 초중력 철퇴",
					"패왕 메테오 중력 강하!"
				)
				_add_stats(mv, 2.4, 0.58, 1.0, 0.0, 0.14)
				if is_c and step == 1:
					_apply_multi_hit(mv, 2, 1.2)
				elif is_c and step == 2:
					_add_stats(mv, 1.0, 0.35, 1.0, 0.0, 0.08)
				elif is_c and step == 4:
					mv["causes_bounce"] = true
					mv["bounce_vy"] = 8.4
					mv["breaks_guard"] = true
				elif is_x:
					_tune_launcher(mv, 9.8, 0.92)
					if step >= 1:
						mv["breaks_guard"] = true
				elif is_dx:
					_add_stats(mv, 1.2, 0.26, 1.0, 3.6)
					mv["breaks_guard"] = true
				elif is_ax:
					_add_stats(mv, 1.2, 0.28)
			else:
				mv["fx_color"] = Color(0.74, 0.28, 1.0)
				_apply_slot_labels(
					mv, slot_kind, step,
					["중력 철퇴 1타", "중력 회전 스윙", "중력 압박 강타!", "중력 분쇄 연타!", "블랙홀 철퇴 피니시!"],
					["지축 올려치기!", "중력 가드 브레이커!"],
					"중력 철퇴 돌진 스윙",
					"초중력 대시 해머!",
					"공중 중력 철퇴 타격",
					"메테오 중력 강하!"
				)
				_add_stats(mv, 1.6, 0.42, 1.04, 0.0, 0.12)
				if is_c and step == 2:
					_add_stats(mv, 0.9, 0.36, 1.0, 0.0, 0.08)
				elif is_c and step == 4:
					mv["causes_bounce"] = true
					mv["bounce_vy"] = 8.2
				elif is_x:
					_tune_launcher(mv, 9.2, 0.86)
					if step >= 1:
						mv["breaks_guard"] = true
				elif is_dx:
					_add_stats(mv, 0.8, 0.20, 1.0, 3.0)
					mv["breaks_guard"] = true

		CSD.AccessoryId.RASENGAN_SCROLL:
			if is_awakened:
				mv["fx_color"] = Color(1.0, 0.44, 0.06)
				mv["acc_vfx_tag"] = "kurama_claw"
				_apply_slot_labels(
					mv, slot_kind, step,
					["구미 차크라 발톱 1타", "구미 발톱 2연격!", "구미 꼬리 연타!", "미수 차크라 후려치기!", "구미 폭발 피니시!"],
					["미수 충격 어퍼컷!", "구미 발톱 대지 강타!"],
					"구미 광속 돌진 발톱!",
					"미수 차크라 대시 격돌!",
					"공중 구미 차크라 발톱",
					"구미 미수 낙하 강타!"
				)
				_add_stats(mv, 2.0, 0.40, 0.90)
				if is_c and (step == 1 or step == 2):
					_apply_multi_hit(mv, 2, 1.1)
				elif is_c and step == 3:
					mv["opens_chase"] = true
				elif is_c and step == 4:
					mv["causes_bounce"] = true
					mv["bounce_vy"] = 8.3
					mv["opens_chase"] = true
				elif is_x:
					_tune_launcher(mv, 9.6, 0.86)
				elif is_dc:
					_apply_multi_hit(mv, 2, 0.8)
				elif is_dx:
					_add_stats(mv, 1.0, 0.22, 1.0, 3.2)
				elif is_ax:
					mv["causes_bounce"] = true
					mv["bounce_vy"] = 8.4
			else:
				mv["fx_color"] = Color(1.0, 0.56, 0.14)
				mv["acc_vfx_tag"] = "spiral_clone"
				_apply_slot_labels(
					mv, slot_kind, step,
					["분신 체술 1타", "그림자 분신 협공!", "우즈마키 연탄!", "분신 연속 돌려차기!", "나선 충격 피니시!"],
					["나선 어퍼컷!", "우즈마키 2천 연탄!"],
					"분신 체술 대시킥",
					"나선환 대시 강타!",
					"공중 분신 협공 킥",
					"우즈마키 발뒤꿈치 강하!"
				)
				_add_stats(mv, 0.6, 0.18, 0.92)
				if is_c and (step == 1 or step == 2):
					_apply_multi_hit(mv, 2, 0.6)
				elif is_c and step == 3:
					mv["opens_chase"] = true
				elif is_c and step == 4:
					mv["causes_bounce"] = true
					mv["bounce_vy"] = 8.0
					mv["opens_chase"] = true
				elif is_x and step == 0:
					_tune_launcher(mv, 8.8, 0.78)
				elif is_dx:
					_add_stats(mv, 0.6, 0.16, 1.0, 2.4)
				elif is_ax:
					mv["causes_bounce"] = true
					mv["bounce_vy"] = 8.3

		CSD.AccessoryId.LIGHTNING_CLAW:
			if is_awakened:
				mv["fx_color"] = Color(0.58, 0.28, 1.0)
				mv["acc_vfx_tag"] = "curse_chidori"
				_apply_slot_labels(
					mv, slot_kind, step,
					["주인2 흑뇌전 발톱", "흑치도리 2연격!", "흑뇌전 섬광 사격!", "주인2 날개 후려치기!", "흑치도리 폭발 피니시!"],
					["주인2 흑뇌 어퍼컷!", "흑치도리 천둥 강타!"],
					"흑치도리 초고속 돌진!",
					"주인2 흑뇌전 돌격!",
					"공중 흑뇌전 발톱",
					"주인2 흑낙뢰 강하!"
				)
				_add_stats(mv, 2.0, 0.36, 0.86)
				if is_c and step == 1:
					_apply_multi_hit(mv, 2, 1.0)
				elif is_c and step == 2:
					mv["spawns_projectile"] = true
				elif is_c and step == 4:
					mv["causes_bounce"] = true
					mv["bounce_vy"] = 8.2
				elif is_x:
					_tune_launcher(mv, 9.6, 0.86)
				elif is_dc:
					_apply_multi_hit(mv, 2, 0.8)
				elif is_dx:
					_add_stats(mv, 1.0, 0.22, 1.0, 3.2)
				elif is_ac:
					mv["spawns_projectile"] = true
			else:
				mv["fx_color"] = Color(0.30, 0.84, 1.0)
				mv["acc_vfx_tag"] = "chidori_spark"
				_apply_slot_labels(
					mv, slot_kind, step,
					["치도리 뇌전 수갑 1타", "치도리 연격 2타!", "뇌둔 섬광 천본!", "치도리 연타 섬격!", "치도리 관통 피니시!"],
					["뇌룡 어퍼컷!", "치도리 유성 강타!"],
					"치도리 고속 관통 돌진",
					"치도리 예창 대시!",
					"공중 치도리 뇌전참",
					"뇌전 낙뢰 강하!"
				)
				_add_stats(mv, 0.7, 0.20, 0.88)
				if is_c and step == 1:
					_apply_multi_hit(mv, 2, 0.6)
				elif is_c and step == 2:
					mv["spawns_projectile"] = true
				elif is_c and step == 4:
					mv["causes_bounce"] = true
					mv["bounce_vy"] = 7.9
				elif is_x and step == 0:
					_tune_launcher(mv, 8.8, 0.78)
				elif is_ac:
					mv["spawns_projectile"] = true
				elif is_dx:
					_add_stats(mv, 0.7, 0.24, 1.0, 2.4)

		CSD.AccessoryId.NARUTO_ITACHI:
			if is_awakened:
				mv["fx_color"] = Color(1.0, 0.36, 0.08)
				mv["acc_vfx_tag"] = "susanoo_blade"
				_apply_slot_labels(
					mv, slot_kind, step,
					["스사노오 화염 영검 1타", "토츠카 2연 베기!", "야사카 곡옥 사격!", "스사노오 거대 베기!", "토츠카 봉인 일섬!"],
					["스사노오 영검 올려베기!", "토츠카 봉인 강타!"],
					"스사노오 영검 돌진!",
					"토츠카 화염 일섬!",
					"공중 스사노오 영검 베기",
					"스사노오 화염 강하참!"
				)
				_add_stats(mv, 2.3, 0.52, 0.94, 0.0, 0.08)
				if is_c and step == 1:
					_apply_multi_hit(mv, 2, 1.2)
				elif is_c and step == 2:
					mv["spawns_projectile"] = true
				elif is_c and step == 4:
					mv["causes_bounce"] = true
					mv["bounce_vy"] = 8.4
				elif is_x:
					_tune_launcher(mv, 9.8, 0.88)
					if step >= 1:
						mv["breaks_guard"] = true
				elif is_dc:
					_add_stats(mv, 0.6, 0.26)
				elif is_dx:
					_add_stats(mv, 1.2, 0.25, 1.0, 3.2)
					mv["breaks_guard"] = true
				elif is_ac:
					mv["spawns_projectile"] = true
			else:
				mv["fx_color"] = Color(0.92, 0.14, 0.22)
				mv["acc_vfx_tag"] = "raven_crow"
				_apply_slot_labels(
					mv, slot_kind, step,
					["까마귀 분신 환술 1타", "까마귀 분신 2연격!", "수리검 환술 투척!", "만화경 교차 타격!", "환술 폭발 피니시!"],
					["츠쿠요미 올려치기!", "아마테라스 일격!"],
					"까마귀 섬광 대시",
					"환술 까마귀 급습!",
					"공중 까마귀 수리검!",
					"흑염 까마귀 강하!"
				)
				_add_stats(mv, 0.7, 0.22, 0.92)
				if is_c and step == 1:
					_apply_multi_hit(mv, 2, 0.6)
				elif is_c and step == 2:
					mv["spawns_projectile"] = true
				elif is_c and step == 3:
					mv["opens_chase"] = true
				elif is_c and step == 4:
					mv["causes_bounce"] = true
					mv["bounce_vy"] = 7.9
				elif is_x and step == 0:
					_tune_launcher(mv, 8.8, 0.78)
				elif is_ac:
					mv["spawns_projectile"] = true

		CSD.AccessoryId.NARUTO_PAIN:
			if is_awakened:
				mv["fx_color"] = Color(0.78, 0.42, 1.0)
				mv["acc_vfx_tag"] = "rinnegan_strike"
				_apply_slot_labels(
					mv, slot_kind, step,
					["구도옥 윤회안 타격", "구도옥 2연 격돌!", "윤회안 척력탄!", "육도 구도옥 연격!", "신라천정 폭발!"],
					["윤회안 만상 올려치기!", "구도옥 신라 강타!"],
					"구도옥 초고속 관통!",
					"윤회안 신라 대시!",
					"공중 구도옥 투척!",
					"지폭천성 강하 충격!"
				)
				_add_stats(mv, 2.2, 0.45, 0.92, 0.0, 0.08)
				if is_c and step == 1:
					_apply_multi_hit(mv, 2, 1.1)
				elif is_c and step == 2:
					mv["spawns_projectile"] = true
				elif is_c and step == 4:
					mv["causes_bounce"] = true
					mv["bounce_vy"] = 8.3
				elif is_x:
					_tune_launcher(mv, 9.6, 0.88)
					if step >= 1:
						mv["breaks_guard"] = true
				elif is_dc:
					_apply_multi_hit(mv, 2, 0.8)
				elif is_dx:
					_add_stats(mv, 1.0, 0.24, 1.0, 3.4)
					mv["breaks_guard"] = true
				elif is_ac:
					mv["spawns_projectile"] = true
			else:
				mv["fx_color"] = Color(0.68, 0.36, 1.0)
				mv["acc_vfx_tag"] = "astra_rod"
				_apply_slot_labels(
					mv, slot_kind, step,
					["흑봉 찌르기 1타", "흑봉 쌍연격!", "척력파 충격탄!", "윤회안 흑봉 난무!", "소신라천정 피니시!"],
					["만상천인 올려치기!", "척력파 분쇄 강타!"],
					"흑봉 고속 찌르기",
					"척력 대시 충격파!",
					"공중 흑봉 연타",
					"천도 척력 강하!"
				)
				_add_stats(mv, 0.9, 0.28, 0.94)
				if is_c and step == 1:
					_apply_multi_hit(mv, 2, 0.6)
				elif is_c and step == 4:
					mv["causes_bounce"] = true
					mv["bounce_vy"] = 8.0
				elif is_x and step == 0:
					_tune_launcher(mv, 8.8, 0.80)
				elif is_dx:
					_add_stats(mv, 0.7, 0.18, 1.0, 2.6)

		CSD.AccessoryId.CYBER_BLADE:
			if is_awakened:
				mv["fx_color"] = Color(0.12, 1.0, 0.86)
				mv["acc_vfx_tag"] = "cyber_overdrive"
				_apply_slot_labels(
					mv, slot_kind, step,
					["오버드라이브 레이저참", "레이저 초고속 2연참!", "오버드라이브 빔파!", "네온 크로스 연참!", "하이퍼 레이저 피니시!"],
					["오버드라이브 레이저 어퍼!", "하이퍼 플라즈마 분쇄!"],
					"오버드라이브 네온 대시!",
					"하이퍼 레이저 일섬!",
					"공중 오버드라이브 빔!",
					"하이퍼 네온 강하참!"
				)
				_add_stats(mv, 2.0, 0.44, 0.84)
				if is_c and (step == 1 or step == 3):
					_apply_multi_hit(mv, 2, 1.0)
				elif is_c and step == 2:
					mv["spawns_projectile"] = true
				elif is_c and step == 4:
					mv["causes_bounce"] = true
					mv["bounce_vy"] = 8.2
				elif is_x:
					_tune_launcher(mv, 9.6, 0.86)
				elif is_dc:
					_apply_multi_hit(mv, 2, 0.8)
				elif is_dx:
					_add_stats(mv, 1.0, 0.22, 0.90, 3.2)
				elif is_ac:
					mv["spawns_projectile"] = true
			else:
				mv["fx_color"] = Color(0.18, 0.94, 1.0)
				mv["acc_vfx_tag"] = "cyber_slash"
				_apply_slot_labels(
					mv, slot_kind, step,
					["플라즈마 광선검 1타", "사이버 2연 베기!", "플라즈마 검파!", "오버클럭 회전참!", "사이버 빔 피니시!"],
					["레이저 올려베기!", "플라즈마 크로스 강타!"],
					"사이버 광속 대시참",
					"플라즈마 돌진 관통!",
					"공중 플라즈마 베기",
					"오버클럭 낙하참!"
				)
				_add_stats(mv, 0.8, 0.26, 0.90)
				if is_c and step == 1:
					_apply_multi_hit(mv, 2, 0.6)
				elif is_c and step == 2:
					mv["spawns_projectile"] = true
				elif is_c and step == 4:
					mv["causes_bounce"] = true
					mv["bounce_vy"] = 7.9
				elif is_x and step == 0:
					_tune_launcher(mv, 8.8, 0.78)
				elif is_dx:
					_add_stats(mv, 0.6, 0.18, 1.0, 2.4)

		_:
			mv["acc_vfx_tag"] = "flame_punch"

	# Projectile C3 casters shouldn't inherit 2-hit Brawler/Spy/Wind/Esper C3 wait unless multi-hit
	if is_c and step == 2 and bool(mv.get("spawns_projectile", false)) and acc_id != CSD.AccessoryId.LOL_YASUO:
		mv["hits"] = 1
		mv["active"] = minf(float(mv.get("active", 0.16)), 0.17)

	# V2 IP convergence & archetype melee separation
	var archetype: String = CSD.get_mercenary_archetype(acc_id)
	var is_ranged_proj: bool = bool(mv.get("spawns_projectile", false))
	if acc_id == CSD.AccessoryId.FLAME_GAUNTLET or acc_id == CSD.AccessoryId.ADMIRAL_ICE:
		mv["damage"] = float(mv.get("damage", 2.2)) * 0.90
		mv["radius"] = maxf(1.55, float(mv.get("radius", 2.4)) - 0.14)
		mv["windup"] = clampf(float(mv.get("windup", 0.09)) * 1.06, 0.055, 0.28)
	elif acc_id in [
		CSD.AccessoryId.RASENGAN_SCROLL, CSD.AccessoryId.LIGHTNING_CLAW,
		CSD.AccessoryId.NARUTO_ITACHI, CSD.AccessoryId.NARUTO_PAIN,
		CSD.AccessoryId.LOL_LEESIN, CSD.AccessoryId.LOL_YASUO,
		CSD.AccessoryId.LOL_ZED, CSD.AccessoryId.LOL_LUX
	]:
		mv["windup"] = clampf(float(mv.get("windup", 0.09)) * 0.88, 0.045, 0.24)
		mv["radius"] = float(mv.get("radius", 2.4)) + (0.14 if archetype == "ranged" else 0.12)
		if is_c and step < 4:
			mv["hitstun"] = maxf(float(mv.get("hitstun", 0.44)), 0.52)

	if archetype == "close":
		mv["windup"] = clampf(float(mv.get("windup", 0.09)) * 0.88, 0.045, 0.22)
		mv["damage"] = float(mv.get("damage", 2.2)) + (0.24 if int(mv.get("hits", 1)) == 1 else 0.12)
	elif archetype == "ranged" and not is_ranged_proj:
		mv["windup"] = clampf(float(mv.get("windup", 0.09)) * 1.18, 0.068, 0.28)
		mv["damage"] = float(mv.get("damage", 2.0)) * 0.84

	# Normalize calibrated damage bands across all 19 crossover accessories & awakening modifiers
	var hit_cnt: int = maxi(1, int(mv.get("hits", 1)))
	var cur_dmg: float = float(mv.get("damage", 2.2))
	if is_c:
		if step >= 4:
			var fin_cap: float = 3.0 if archetype == "ranged" else 3.5
			mv["damage"] = snappedf(clampf(cur_dmg, 2.4, fin_cap), 0.1)
		elif hit_cnt >= 2:
			var m_cap: float = 1.9 if archetype == "ranged" else 2.2
			mv["damage"] = snappedf(clampf(cur_dmg, 1.5, m_cap), 0.1)
		else:
			var s_min: float = 2.1 if archetype == "close" else 1.5
			var s_max: float = 2.2 if archetype == "ranged" else 3.0
			mv["damage"] = snappedf(clampf(cur_dmg, s_min, s_max), 0.1)
	elif is_dc or is_ac:
		if hit_cnt >= 2:
			mv["damage"] = snappedf(clampf(cur_dmg, 1.5, 2.2), 0.1)
		else:
			var da_max: float = 2.4 if archetype == "ranged" else 3.0
			mv["damage"] = snappedf(clampf(cur_dmg, 1.6, da_max), 0.1)
	elif is_x or is_dx or is_ax:
		if hit_cnt >= 2:
			mv["damage"] = snappedf(clampf(cur_dmg, 2.1, 3.2), 0.1)
		else:
			var x_max: float = 5.4 if archetype == "ranged" else 6.5
			mv["damage"] = snappedf(clampf(cur_dmg, 4.0, x_max), 0.1)

	# Wave 15A: Tighten oversized Legacy/Generic melee reach + Lost Saga sticky KB, kneel linkers & 3-beat recovery clarity
	if not mv.has("melee_reach"):
		mv["radius"] = snappedf(clampf(float(mv.get("radius", 2.2)) * 0.72, 1.45, 2.35), 0.05)
	if acc_id == CSD.AccessoryId.OP_KAIDO and is_c and step < 4:
		mv["windup"] = clampf(maxf(float(mv.get("windup", 0.10)), 0.105), 0.105, 0.155)
	if is_c and step < 4:
		mv["kb_vert"] = 0.0
		mv["causes_knockdown"] = false
		if not bool(mv.get("opens_chase", false)) or acc_id != CSD.AccessoryId.LOL_YASUO:
			var tgt_kbh: float = 0.50 if bool(mv.get("kneel_stagger", false)) else clampf(float(mv.get("kb_horiz", 0.85)), 0.50, 1.45)
			mv["kb_horiz"] = tgt_kbh
		mv["hitstun"] = maxf(float(mv.get("hitstun", 0.54)), 0.54)
		mv["recovery"] = clampf(float(mv.get("recovery", 0.22)), 0.21, 0.29)
	elif is_c and step >= 4:
		mv["kb_horiz"] = clampf(float(mv.get("kb_horiz", 12.8)), 10.5, 14.5)
		mv["kb_vert"] = clampf(float(mv.get("kb_vert", 4.8)), 4.2, 6.0)
		mv["causes_knockdown"] = true
		mv["recovery"] = clampf(float(mv.get("recovery", 0.30)), 0.26, 0.34)
	elif is_dc:
		mv["kb_horiz"] = 0.54
		mv["kb_vert"] = 0.0
		mv["causes_knockdown"] = false
		mv["hitstun"] = clampf(float(mv.get("hitstun", 0.78)), 0.72, 0.88)
		mv["fighter_hit_reaction"] = "kneel"
		mv["kneel_stagger"] = true
		mv["recovery"] = clampf(float(mv.get("recovery", 0.24)), 0.22, 0.30)
	elif is_dx:
		mv["kb_horiz"] = clampf(float(mv.get("kb_horiz", 1.1)), 0.70, 1.40)
		mv["kb_vert"] = clampf(float(mv.get("kb_vert", 9.6)), 9.2, 10.4)
		mv["opens_chase"] = true
		mv["causes_knockdown"] = false
		mv["causes_bounce"] = false
		mv["hitstun"] = maxf(float(mv.get("hitstun", 0.96)), 0.94)
		mv["recovery"] = clampf(float(mv.get("recovery", 0.28)), 0.25, 0.34)
	elif is_ac:
		mv["kb_horiz"] = clampf(float(mv.get("kb_horiz", 1.1)), 0.50, 1.50)
		mv["causes_knockdown"] = false
		mv["recovery"] = clampf(float(mv.get("recovery", 0.24)), 0.21, 0.30)
	elif is_ax:
		mv["kb_horiz"] = clampf(float(mv.get("kb_horiz", 1.4)), 0.50, 1.80)
		mv["recovery"] = clampf(float(mv.get("recovery", 0.28)), 0.24, 0.34)

	resolve_motion_sync(mv, acc_id, _slot_key_from_parts(slot_kind, step), is_awakened, awakening_stage)
	return mv


static func _pick_tilt(slot_kind: String, step: int) -> float:
	match slot_kind:
		"x":
			return 82.0 if step == 0 else -76.0
		"d_c":
			return -14.0
		"d_x":
			return 24.0
		"air_c":
			return 44.0
		"air_x":
			return -62.0
		_:
			match step:
				0:
					return 12.0
				1:
					return -22.0
				2:
					return 26.0
				3:
					return -34.0
				_:
					return 16.0


static func spawn_basic_vfx(
	vfx_parent: Node,
	origin: Vector3,
	ground_pos: Vector3,
	facing: Vector3,
	move: Dictionary,
	reach_mult: float
) -> bool:
	if vfx_parent == null or not is_instance_valid(vfx_parent):
		return false
	var vtag: String = str(move.get("acc_vfx_tag", ""))
	if vtag == "":
		return false

	var dir: Vector3 = Vector3(facing.x, 0.0, facing.z)
	if dir.length_squared() < 0.0001:
		dir = Vector3.FORWARD
	else:
		dir = dir.normalized()

	var slot_kind: String = str(move.get("acc_slot_kind", "c"))
	var step: int = int(move.get("acc_step", 0))
	var raw_col: Variant = move.get("fx_color", Color.WHITE)
	var col: Color = raw_col if raw_col is Color else Color.WHITE
	var is_awakened_mv: bool = bool(move.get("is_awakened_move", false))
	var is_c1: bool = (slot_kind == "c" and step == 0)
	var is_c2: bool = (slot_kind == "c" and step == 1)
	var is_c3: bool = (slot_kind == "c" and step == 2)
	var is_c4: bool = (slot_kind == "c" and step == 3)
	var is_c5: bool = (slot_kind == "c" and step >= 4)
	var is_heavy: bool = ((slot_kind == "x" and step >= 2) or slot_kind == "d_x" or slot_kind == "air_x" or is_c5 or slot_kind == "cx_branch")
	var is_launcher: bool = (slot_kind == "cx_branch" or (slot_kind == "x" and step == 1))
	var is_dash: bool = (slot_kind == "d_c" or slot_kind == "d_x")

	var sc: float = clampf(reach_mult, 0.85, 1.75) * (1.20 if is_heavy else (1.10 if (is_c3 or is_c4) else (0.94 if is_c1 else 1.0)))
	var tilt: float = _pick_tilt(slot_kind, step)
	var sock: String = str(move.get("emit_socket", ""))
	var is_tip_sock: bool = (sock == "weapon_tip")
	var is_foot_sock: bool = (sock == "right_foot" or sock == "left_foot")
	var front: Vector3 = origin + dir * (0.14 * sc if is_tip_sock else 0.36 * sc)
	var tip: Vector3 = origin + dir * (0.28 * sc if is_tip_sock else 0.92 * sc)
	var beam_start: Vector3 = origin + dir * (0.06 if is_tip_sock else 0.22)
	var g_ring: Vector3 = Vector3(origin.x + dir.x * (0.18 if is_tip_sock else 0.38), ground_pos.y + 0.14, origin.z + dir.z * (0.18 if is_tip_sock else 0.38))
	var yaw: float = atan2(dir.x, dir.z)

	match vtag:
		"drake_thunder_strike":
			VFX.spawn_slash_arc(vfx_parent, front, dir, Color(0.60, 0.18, 0.96), Vector3(2.65 * sc, 0.30, 1.15), 0.22, tilt)
			if is_c2:
				VFX.spawn_slash_arc(vfx_parent, front + Vector3(0.0, 0.16, 0.0), dir, Color(0.84, 0.42, 1.0), Vector3(2.40 * sc, 0.24, 1.02), 0.20, -tilt)
			if is_c3 or is_heavy:
				VFX.spawn_haki_lightning(vfx_parent, tip, 2.2 * sc, 5 if is_heavy else 4, 0.24)
			if is_c4 or is_heavy or is_dash:
				VFX.spawn_shockwave_ring(vfx_parent, g_ring, Color(0.68, 0.24, 1.0), 0.32, 3.2 * sc, 0.22)
			if is_heavy:
				VFX.spawn_burst(vfx_parent, tip, Color(0.68, 0.22, 1.0), 0.36, 3.0 * sc, 0.24)
			SFX.play(vfx_parent, "hit_heavy" if is_heavy else "dash", -9.0, 0.78 if is_heavy else 0.92)
			return true

		"drake_dragon_claw":
			VFX.spawn_melee_smear(vfx_parent, front, dir, Color(0.16, 0.90, 1.0), "dragon_claw", sc * 1.24)
			if is_c2 or slot_kind == "air_c":
				VFX.spawn_burst(vfx_parent, tip, Color(1.0, 0.42, 0.08), 0.34, 2.8 * sc, 0.22)
			elif is_c3:
				VFX.spawn_haki_lightning(vfx_parent, tip, 2.2 * sc, 4, 0.22)
			elif is_c4 or is_heavy:
				VFX.spawn_shockwave_ring(vfx_parent, g_ring, Color(0.18, 0.94, 1.0), 0.42, 3.8 * sc, 0.24)
			SFX.play(vfx_parent, "special" if is_heavy else "dash", -8.5, 0.84)
			return true

		"drake_hybrid_strike":
			VFX.spawn_slash_arc(vfx_parent, front, dir, Color(0.58, 0.28, 1.0), Vector3(2.85 * sc, 0.32, 1.22), 0.22, tilt)
			VFX.spawn_lightning_bolt(vfx_parent, origin, tip + dir * (1.2 * sc), Color(0.24, 0.92, 1.0), 6, 0.22)
			if is_c2 or is_c3 or is_heavy:
				VFX.spawn_haki_lightning(vfx_parent, tip, 2.4 * sc, 5 if is_heavy else 4, 0.24)
			if is_c4 or is_heavy or is_dash:
				VFX.spawn_shockwave_ring(vfx_parent, g_ring, Color(0.56, 0.30, 1.0), 0.38, 3.6 * sc, 0.24)
			SFX.play(vfx_parent, "hit_heavy" if is_heavy else "special", -8.0, 0.86)
			return true

		"leesin_strike":
			var punch_dir: Vector3 = (dir * 0.48 + Vector3.UP).normalized() if is_launcher else dir
			if is_foot_sock:
				VFX.spawn_slash_arc(vfx_parent, front, dir, Color(1.0, 0.64, 0.20), Vector3(2.40 * sc, 0.25, 1.05), 0.19, tilt)
				VFX.spawn_shockwave_ring(vfx_parent, g_ring + dir * 0.35 if is_heavy else tip, Color(1.0, 0.68, 0.24), 0.28, (3.0 if is_heavy else 2.4) * sc, 0.20)
				VFX.spawn_foot_dust(vfx_parent, g_ring, Color(1.0, 0.72, 0.32))
			elif is_c1:
				VFX.spawn_punch_thrust(vfx_parent, origin + dir * 0.25, dir, Color(1.0, 0.62, 0.22), 1.24 * sc, 0.16)
			elif is_c2:
				VFX.spawn_punch_thrust(vfx_parent, origin + dir * 0.25, dir, Color(1.0, 0.56, 0.16), 1.40 * sc, 0.19)
				VFX.spawn_slash_arc(vfx_parent, front, dir, Color(1.0, 0.78, 0.32), Vector3(1.95 * sc, 0.22, 0.86), 0.17, -20.0)
			elif is_c3 or is_c4:
				VFX.spawn_slash_arc(vfx_parent, front, dir, Color(1.0, 0.64, 0.20), Vector3(2.35 * sc, 0.25, 1.02), 0.19, tilt)
				VFX.spawn_shockwave_ring(vfx_parent, g_ring + dir * 0.4, Color(1.0, 0.68, 0.24), 0.26, 2.6 * sc, 0.19)
			else:
				VFX.spawn_punch_thrust(vfx_parent, origin + dir * 0.25, punch_dir, Color(1.0, 0.54, 0.14), 1.54 * sc, 0.22)
				VFX.spawn_slash_arc(vfx_parent, front, dir, Color(1.0, 0.78, 0.32), Vector3(2.40 * sc, 0.26, 1.05), 0.20, tilt)
				VFX.spawn_shockwave_ring(vfx_parent, g_ring, Color(1.0, 0.62, 0.20), 0.30, 3.1 * sc, 0.22)
				VFX.spawn_foot_dust(vfx_parent, g_ring, Color(1.0, 0.72, 0.32))
			SFX.play(vfx_parent, "hit_heavy" if is_heavy else "dash", -10.0, 1.02 if is_heavy else (1.38 if is_c1 else 1.24))
			return true

		"storm_dragon_leesin":
			var sd_dir: Vector3 = (dir * 0.46 + Vector3.UP).normalized() if is_launcher else dir
			if is_foot_sock:
				VFX.spawn_slash_arc(vfx_parent, front, dir, Color(0.35, 0.90, 1.0), Vector3(2.55 * sc, 0.26, 1.12), 0.20, tilt)
				VFX.spawn_foot_dust(vfx_parent, g_ring, Color(0.45, 0.92, 1.0))
			else:
				VFX.spawn_punch_thrust(vfx_parent, origin + dir * 0.25, sd_dir, Color(0.32, 0.88, 1.0), 1.55 * sc, 0.22)
			if is_c2 or is_c3 or is_c4 or is_heavy:
				VFX.spawn_lightning_bolt(vfx_parent, origin, tip + dir * (1.1 * sc), Color(0.55, 0.94, 1.0), 6, 0.20)
			if is_c3 or is_c4 or is_heavy or is_dash:
				VFX.spawn_shockwave_ring(vfx_parent, tip, Color(0.35, 0.88, 1.0), 0.28, 3.0 * sc, 0.22)
			if is_heavy:
				VFX.spawn_haki_lightning(vfx_parent, tip, 2.2 * sc, 5, 0.24)
			SFX.play(vfx_parent, "special" if is_heavy else "dash", -9.5, 1.22)
			return true

		"yasuo_wind":
			if is_c1:
				VFX.spawn_punch_thrust(vfx_parent, origin + dir * 0.30, dir, Color(0.34, 0.94, 1.0), 1.65 * sc, 0.16)
			elif is_c2:
				VFX.spawn_slash_arc(vfx_parent, front, dir, Color(0.24, 0.90, 1.0), Vector3(2.45 * sc, 0.25, 1.05), 0.19, 14.0)
				VFX.spawn_slash_arc(vfx_parent, front + Vector3(0.0, 0.14, 0.0), dir, Color(0.68, 0.98, 1.0), Vector3(2.20 * sc, 0.22, 0.95), 0.19, -22.0)
			elif is_c3 or is_c4:
				VFX.spawn_slash_arc(vfx_parent, front, dir, Color(0.24, 0.90, 1.0), Vector3(2.55 * sc, 0.26, 1.10), 0.20, tilt)
				VFX.spawn_tornado_vortex(vfx_parent, g_ring + dir * 0.8, dir, 3.8 * sc, Color(0.32, 0.94, 1.0), 0.28)
			else:
				VFX.spawn_slash_arc(vfx_parent, front, dir, Color(0.24, 0.90, 1.0), Vector3(2.65 * sc, 0.28, 1.14), 0.22, tilt)
				VFX.spawn_shockwave_ring(vfx_parent, tip, Color(0.45, 0.96, 1.0), 0.26, 2.9 * sc, 0.20)
			SFX.play(vfx_parent, "dash", -11.0, 1.18 if is_heavy else 1.42)
			return true

		"nightbringer_yasuo":
			if is_c1:
				VFX.spawn_punch_thrust(vfx_parent, origin + dir * 0.30, dir, Color(1.0, 0.34, 0.08), 1.75 * sc, 0.17)
			elif is_c2:
				VFX.spawn_slash_arc(vfx_parent, front, dir, Color(1.0, 0.28, 0.06), Vector3(2.65 * sc, 0.28, 1.14), 0.20, 16.0)
				VFX.spawn_slash_arc(vfx_parent, front + Vector3(0.0, 0.16, 0.0), dir, Color(1.0, 0.62, 0.12), Vector3(2.45 * sc, 0.26, 1.05), 0.20, -20.0)
			elif is_c3 or is_c4:
				VFX.spawn_tornado_vortex(vfx_parent, g_ring + dir * 0.8, dir, 4.2 * sc, Color(1.0, 0.34, 0.08), 0.30)
			else:
				VFX.spawn_slash_arc(vfx_parent, front, dir, Color(1.0, 0.28, 0.06), Vector3(2.85 * sc, 0.30, 1.22), 0.22, tilt)
				VFX.spawn_burst(vfx_parent, tip, Color(1.0, 0.32, 0.06), 0.30, 2.7 * sc, 0.22)
			SFX.play(vfx_parent, "special" if is_heavy else "dash", -9.5, 1.12)
			return true

		"zed_shadow":
			if is_c1:
				VFX.spawn_slash_arc(vfx_parent, front, dir, Color(0.92, 0.14, 0.46), Vector3(2.05 * sc, 0.22, 0.90), 0.16, 10.0)
			elif is_c2:
				VFX.spawn_slash_arc(vfx_parent, front, dir, Color(0.92, 0.14, 0.46), Vector3(2.25 * sc, 0.24, 0.98), 0.18, 22.0)
				VFX.spawn_slash_arc(vfx_parent, front + Vector3(0.0, 0.12, 0.0), dir, Color(0.28, 0.05, 0.18), Vector3(2.15 * sc, 0.22, 0.94), 0.18, -22.0)
			elif is_c3:
				VFX.spawn_hit_sparks(vfx_parent, origin + dir * 0.7, Color(0.94, 0.18, 0.50), 6, 2.0 * sc, 0.18)
				VFX.spawn_slash_arc(vfx_parent, front, dir, Color(0.92, 0.14, 0.46), Vector3(2.30 * sc, 0.20, 0.95), 0.18, 0.0)
			else:
				VFX.spawn_slash_arc(vfx_parent, front, dir, Color(0.92, 0.14, 0.46), Vector3(2.50 * sc, 0.26, 1.08), 0.20, tilt)
				VFX.spawn_afterimage(vfx_parent, origin - dir * 0.45, 0.34, 1.58, Color(0.88, 0.14, 0.44), yaw, 0.26)
				if is_heavy:
					VFX.spawn_burst(vfx_parent, tip, Color(0.92, 0.14, 0.46), 0.28, 2.5 * sc, 0.20)
			SFX.play(vfx_parent, "hit_heavy" if is_heavy else "dash", -10.5, 1.44)
			return true

		"galaxy_zed":
			VFX.spawn_slash_arc(vfx_parent, front, dir, Color(0.68, 0.24, 1.0), Vector3(2.50 * sc, 0.26, 1.08), 0.19, tilt)
			VFX.spawn_slash_arc(vfx_parent, front + Vector3(0.0, 0.14, 0.0), dir, Color(0.22, 0.92, 1.0), Vector3(2.30 * sc, 0.24, 1.00), 0.19, -tilt)
			if is_c3 or is_heavy or is_dash:
				VFX.spawn_hit_sparks(vfx_parent, tip, Color(0.74, 0.32, 1.0), 7, 2.2 * sc, 0.20)
			SFX.play(vfx_parent, "special" if is_heavy else "dash", -10.0, 1.38)
			return true

		"lux_bolt":
			if str(move.get("motion_style", "")) == "beam_cast" and not is_c5 and not is_heavy:
				VFX.spawn_light_beam(vfx_parent, beam_start, origin + dir * (2.65 * sc), 0.13, 0.17)
				VFX.spawn_shockwave_ring(vfx_parent, beam_start + dir * 0.18, Color(1.0, 0.94, 0.44), 0.18, 2.0 * sc, 0.18, dir)
			elif is_c5 or (is_heavy and str(move.get("motion_style", "")) == "beam_cast"):
				VFX.spawn_final_spark_beam(vfx_parent, beam_start, dir, 3.0 * sc, 0.20, Color(1.0, 0.94, 0.44), 0.22)
				VFX.spawn_burst(vfx_parent, tip, Color(1.0, 0.96, 0.65), 0.26, 2.6 * sc, 0.20)
			else:
				VFX.spawn_slash_arc(vfx_parent, front, dir, Color(1.0, 0.92, 0.36), Vector3(2.35 * sc, 0.24, 1.00), 0.20, tilt)
				VFX.spawn_burst(vfx_parent, tip, Color(1.0, 0.95, 0.55), 0.22, 2.2 * sc, 0.19)
			SFX.play(vfx_parent, "tag" if is_heavy else "dash", -10.5, 1.35)
			return true

		"cosmic_lux":
			if str(move.get("motion_style", "")) == "beam_cast" and not is_heavy:
				VFX.spawn_light_beam(vfx_parent, beam_start, origin + dir * (3.05 * sc), 0.18, 0.20)
				VFX.spawn_hit_sparks(vfx_parent, tip, Color(0.98, 0.88, 1.0), 6, 2.0 * sc, 0.19, dir)
			elif is_heavy and str(move.get("motion_style", "")) == "beam_cast":
				VFX.spawn_final_spark_beam(vfx_parent, beam_start, dir, 3.4 * sc, 0.24, Color(1.0, 0.90, 0.58), 0.24)
			else:
				VFX.spawn_slash_arc(vfx_parent, front, dir, Color(1.0, 0.88, 0.55), Vector3(2.55 * sc, 0.26, 1.10), 0.20, tilt)
				VFX.spawn_shockwave_ring(vfx_parent, tip, Color(0.76, 0.62, 1.0), 0.24, 2.6 * sc, 0.20, dir)
			SFX.play(vfx_parent, "special" if is_heavy else "tag", -9.5, 1.32)
			return true

		"rubber_stretch":
			var r_side := dir.cross(Vector3.UP).normalized()
			if is_foot_sock:
				VFX.spawn_slash_arc(vfx_parent, front, dir, Color(1.0, 0.34, 0.24), Vector3(2.65 * sc, 0.24, 1.15), 0.20, tilt)
				VFX.spawn_dust(vfx_parent, g_ring + dir * 0.25, 3)
				if is_heavy:
					VFX.spawn_burst(vfx_parent, tip, Color(1.0, 0.36, 0.22), 0.32, 2.6 * sc, 0.22)
			elif is_c2:
				VFX.spawn_slash_arc(vfx_parent, front + dir * 0.15, dir, Color(1.0, 0.34, 0.24), Vector3(2.85 * sc, 0.22, 1.25), 0.20, -14.0)
				VFX.spawn_rubber_arm(vfx_parent, origin, dir, 2.85 * sc, 0.34, 0.18)
			elif is_c3:
				VFX.spawn_gatling_fists(vfx_parent, origin, dir, 6, 3.0 * sc)
			elif is_heavy:
				VFX.spawn_rubber_arm(vfx_parent, origin + r_side * 0.24, dir, 2.95 * sc, 0.38, 0.20)
				VFX.spawn_rubber_arm(vfx_parent, origin - r_side * 0.24, dir, 2.95 * sc, 0.38, 0.20)
				VFX.spawn_burst(vfx_parent, tip, Color(1.0, 0.36, 0.22), 0.32, 2.6 * sc, 0.22)
				VFX.spawn_dust(vfx_parent, g_ring + dir * 0.25, 3)
			else:
				VFX.spawn_rubber_arm(vfx_parent, origin, dir, 2.65 * sc, 0.34, 0.18)
			VFX.spawn_shockwave_ring(vfx_parent, tip, Color(1.0, 0.32, 0.24), 0.22, 2.3 * sc, 0.18, dir)
			SFX.play(vfx_parent, "hit_light" if is_heavy else "dash", -10.5, 1.24)
			return true

		"gear5_punch":
			var g_side := dir.cross(Vector3.UP).normalized()
			if is_foot_sock:
				VFX.spawn_slash_arc(vfx_parent, front, dir, Color(0.98, 0.99, 1.0), Vector3(2.90 * sc, 0.28, 1.24), 0.22, tilt)
				VFX.spawn_dust(vfx_parent, g_ring + dir * 0.30, 4)
				if is_heavy or is_c4:
					VFX.spawn_burst(vfx_parent, tip, Color(0.98, 0.99, 1.0), 0.34, 2.8 * sc, 0.22)
			elif is_c3:
				VFX.spawn_gatling_fists(vfx_parent, origin, dir, 6, 3.3 * sc)
			elif is_heavy:
				VFX.spawn_rubber_arm(vfx_parent, origin + g_side * 0.28, dir, 3.25 * sc, 0.48, 0.22)
				VFX.spawn_rubber_arm(vfx_parent, origin - g_side * 0.28, dir, 3.25 * sc, 0.48, 0.22)
				VFX.spawn_burst(vfx_parent, tip, Color(0.98, 0.99, 1.0), 0.34, 2.8 * sc, 0.22)
				VFX.spawn_dust(vfx_parent, g_ring + dir * 0.30, 4)
			else:
				VFX.spawn_rubber_arm(vfx_parent, origin, dir, 3.05 * sc, 0.46, 0.20)
			VFX.spawn_shockwave_ring(vfx_parent, tip, Color(0.98, 0.99, 1.0), 0.28, 2.9 * sc, 0.20, dir)
			if is_heavy:
				VFX.spawn_haki_lightning(vfx_parent, tip + dir * 0.25, 2.1 * sc, 4, 0.20)
			SFX.play(vfx_parent, "hit_heavy" if is_heavy else "dash", -9.5, 1.15)
			return true

		"ronin_triple":
			if is_c1:
				VFX.spawn_slash_arc(vfx_parent, front, dir, Color(0.24, 0.95, 0.56), Vector3(2.25 * sc, 0.22, 0.96), 0.17, 12.0)
			elif is_c2:
				VFX.spawn_slash_arc(vfx_parent, front, dir, Color(0.24, 0.95, 0.56), Vector3(2.40 * sc, 0.24, 1.02), 0.19, 20.0)
				VFX.spawn_slash_arc(vfx_parent, front + Vector3(0.0, 0.16, 0.0), dir, Color(0.62, 1.0, 0.78), Vector3(2.20 * sc, 0.22, 0.95), 0.19, -22.0)
			else:
				VFX.spawn_slash_arc(vfx_parent, front, dir, Color(0.24, 0.95, 0.56), Vector3(2.55 * sc, 0.25, 1.08), 0.20, tilt)
				VFX.spawn_slash_arc(vfx_parent, front + Vector3(0.0, 0.16, 0.0), dir, Color(0.62, 1.0, 0.78), Vector3(2.35 * sc, 0.22, 0.98), 0.20, -tilt)
				VFX.spawn_slash_arc(vfx_parent, front + Vector3(0.0, 0.30, 0.0), dir, Color(0.18, 0.88, 0.48), Vector3(2.15 * sc, 0.20, 0.92), 0.19, 0.0)
			if is_c4 or is_heavy or is_launcher:
				VFX.spawn_tornado_vortex(vfx_parent, g_ring + dir * 0.7, dir, 2.8 * sc, Color(0.24, 0.95, 0.56), 0.24)
			if is_heavy or is_dash:
				VFX.spawn_foot_dust(vfx_parent, g_ring, Color(0.32, 0.96, 0.62))
			SFX.play(vfx_parent, "hit_heavy" if is_heavy else "dash", -10.5, 1.28)
			return true

		"ronin_tempest":
			VFX.spawn_slash_arc(vfx_parent, front, dir, Color(0.46, 0.18, 0.96), Vector3(2.70 * sc, 0.28, 1.16), 0.21, tilt)
			VFX.spawn_slash_arc(vfx_parent, front + Vector3(0.0, 0.18, 0.0), dir, Color(0.24, 0.96, 0.62), Vector3(2.50 * sc, 0.26, 1.06), 0.21, -tilt)
			VFX.spawn_slash_arc(vfx_parent, front + Vector3(0.0, 0.34, 0.0), dir, Color(0.68, 0.32, 1.0), Vector3(2.35 * sc, 0.24, 1.00), 0.20, 0.0)
			if is_c4 or is_heavy or is_launcher:
				VFX.spawn_tornado_vortex(vfx_parent, g_ring + dir * 0.8, dir, 3.0 * sc, Color(0.54, 0.22, 1.0), 0.26)
			if is_c3 or is_heavy:
				VFX.spawn_haki_lightning(vfx_parent, tip, 2.1 * sc, 4, 0.20)
			SFX.play(vfx_parent, "special" if is_heavy else "dash", -9.5, 1.14)
			return true

		"flame_punch":
			var f_dir: Vector3 = (dir * 0.45 + Vector3.UP).normalized() if is_launcher else dir
			if is_c1:
				VFX.spawn_punch_thrust(vfx_parent, origin + dir * 0.26, f_dir, Color(1.0, 0.48, 0.12), 1.32 * sc, 0.17)
			elif is_c2:
				VFX.spawn_slash_arc(vfx_parent, front, dir, Color(1.0, 0.42, 0.08), Vector3(2.30 * sc, 0.24, 1.00), 0.19, -18.0)
				VFX.spawn_burst(vfx_parent, tip, Color(1.0, 0.36, 0.06), 0.24, 2.1 * sc, 0.18)
			elif is_c3:
				VFX.spawn_punch_thrust(vfx_parent, origin + dir * 0.26, dir, Color(1.0, 0.36, 0.06), 1.65 * sc, 0.20)
				VFX.spawn_shockwave_ring(vfx_parent, origin + dir * 0.7, Color(1.0, 0.48, 0.12), 0.24, 2.4 * sc, 0.18)
			elif is_c4:
				VFX.spawn_slash_arc(vfx_parent, front, dir, Color(1.0, 0.48, 0.10), Vector3(2.40 * sc, 0.26, 1.05), 0.20, 22.0)
				VFX.spawn_burst(vfx_parent, tip, Color(1.0, 0.32, 0.06), 0.28, 2.5 * sc, 0.20)
			else:
				if slot_kind != "air_c":
					VFX.spawn_flame_pillar(vfx_parent, Vector3(tip.x, ground_pos.y, tip.z), 2.8 * sc, 0.90 * sc, Color(1.0, 0.34, 0.06), 0.26)
				VFX.spawn_punch_thrust(vfx_parent, origin + dir * 0.26, f_dir, Color(1.0, 0.38, 0.08), 1.62 * sc, 0.22)
			SFX.play(vfx_parent, "special" if is_heavy else "dash", -10.5, 1.12)
			return true

		"ace_emperor":
			var ae_dir: Vector3 = (dir * 0.45 + Vector3.UP).normalized() if is_launcher else dir
			VFX.spawn_punch_thrust(vfx_parent, origin + dir * 0.26, ae_dir, Color(1.0, 0.26, 0.04), 1.60 * sc, 0.22)
			if is_heavy or is_c3:
				VFX.spawn_flame_pillar(vfx_parent, Vector3(tip.x, ground_pos.y, tip.z), 3.0 * sc, 0.95 * sc, Color(1.0, 0.32, 0.06), 0.28)
			else:
				VFX.spawn_slash_arc(vfx_parent, front, dir, Color(1.0, 0.48, 0.08), Vector3(2.45 * sc, 0.26, 1.06), 0.20, tilt)
				VFX.spawn_burst(vfx_parent, tip, Color(1.0, 0.28, 0.04), 0.28, 2.5 * sc, 0.20)
			SFX.play(vfx_parent, "special" if is_heavy else "dash", -9.5, 1.04)
			return true

		"shanks_haki":
			if is_c1:
				VFX.spawn_slash_arc(vfx_parent, front, dir, Color(0.96, 0.14, 0.26), Vector3(2.30 * sc, 0.24, 1.00), 0.18, 12.0)
			elif is_c2:
				VFX.spawn_slash_arc(vfx_parent, front, dir, Color(0.96, 0.14, 0.26), Vector3(2.55 * sc, 0.26, 1.10), 0.20, 22.0)
				VFX.spawn_slash_arc(vfx_parent, front + Vector3(0.0, 0.14, 0.0), dir, Color(1.0, 0.36, 0.42), Vector3(2.35 * sc, 0.24, 1.02), 0.20, -22.0)
			elif is_c3 or is_c4:
				VFX.spawn_slash_arc(vfx_parent, front, dir, Color(0.96, 0.14, 0.26), Vector3(2.75 * sc, 0.28, 1.18), 0.22, tilt)
				VFX.spawn_haki_lightning(vfx_parent, tip, 2.2 * sc, 4, 0.22)
			else:
				VFX.spawn_slash_arc(vfx_parent, front, dir, Color(1.0, 0.08, 0.22), Vector3(2.90 * sc, 0.32, 1.24), 0.23, tilt)
				VFX.spawn_haki_lightning(vfx_parent, tip, 2.6 * sc, 5, 0.24)
				VFX.spawn_shockwave_ring(vfx_parent, g_ring, Color(0.96, 0.12, 0.24), 0.34, 3.3 * sc, 0.22)
			SFX.play(vfx_parent, "hit_heavy" if is_heavy else "dash", -9.5, 0.96)
			return true

		"shanks_emperor":
			VFX.spawn_slash_arc(vfx_parent, front, dir, Color(1.0, 0.08, 0.20), Vector3(2.85 * sc, 0.32, 1.24), 0.22, tilt)
			VFX.spawn_haki_lightning(vfx_parent, tip, 2.5 * sc, 5 if is_heavy else 4, 0.24)
			if is_heavy or is_dash or is_c4:
				VFX.spawn_shockwave_ring(vfx_parent, g_ring, Color(1.0, 0.12, 0.26), 0.34, 3.4 * sc, 0.22)
			SFX.play(vfx_parent, "special" if is_heavy else "hit_heavy", -8.5, 0.90)
			return true

		"law_room":
			if is_c1 or is_c2:
				VFX.spawn_slash_arc(vfx_parent, front + dir * 0.25, dir, Color(0.22, 0.92, 1.0), Vector3(2.75 * sc, 0.22, 1.15), 0.19, tilt)
			elif is_c3:
				VFX.spawn_slash_arc(vfx_parent, front + dir * 0.25, dir, Color(0.22, 0.92, 1.0), Vector3(2.85 * sc, 0.24, 1.20), 0.20, 18.0)
				VFX.spawn_lightning_bolt(vfx_parent, origin, tip + dir * (1.0 * sc), Color(0.32, 0.96, 1.0), 5, 0.19)
			else:
				VFX.spawn_room_dome(vfx_parent, tip, 1.65 * sc if is_heavy else 1.25 * sc, 0.24)
				VFX.spawn_slash_arc(vfx_parent, front + dir * 0.30, dir, Color(0.24, 0.94, 1.0), Vector3(2.95 * sc, 0.24, 1.24), 0.21, tilt)
			VFX.spawn_shockwave_ring(vfx_parent, tip, Color(0.24, 0.94, 1.0), 0.24, 2.6 * sc, 0.19)
			SFX.play(vfx_parent, "special" if is_heavy else "dash", -10.5, 1.36)
			return true

		"law_kroom":
			VFX.spawn_slash_arc(vfx_parent, front + dir * 0.32, dir, Color(0.18, 1.0, 0.78), Vector3(3.05 * sc, 0.26, 1.28), 0.22, tilt)
			VFX.spawn_lightning_bolt(vfx_parent, origin, tip + dir * (1.2 * sc), Color(0.22, 1.0, 0.84), 6, 0.20)
			if is_heavy or is_c3 or is_c4:
				VFX.spawn_room_dome(vfx_parent, tip, 1.85 * sc, 0.28)
			SFX.play(vfx_parent, "special" if is_heavy else "dash", -9.5, 1.28)
			return true

		"magma_fist":
			if is_heavy or is_dash or is_c3 or is_c4:
				VFX.spawn_magma_fist(vfx_parent, origin, dir, (2.6 if is_heavy else 2.2) * sc, 0.36, 0.22)
				VFX.spawn_burst(vfx_parent, tip, Color(1.0, 0.26, 0.03), 0.28, 2.6 * sc, 0.22)
				if is_heavy:
					VFX.spawn_shockwave_ring(vfx_parent, g_ring, Color(1.0, 0.24, 0.03), 0.34, 3.2 * sc, 0.24)
			else:
				VFX.spawn_punch_thrust(vfx_parent, origin + dir * 0.26, dir, Color(1.0, 0.26, 0.03), 1.48 * sc, 0.20)
				VFX.spawn_burst(vfx_parent, tip, Color(1.0, 0.32, 0.04), 0.24, 2.1 * sc, 0.19)
			SFX.play(vfx_parent, "hit_heavy" if is_heavy else "dash", -9.5, 0.84)
			return true

		"magma_awaken":
			VFX.spawn_magma_fist(vfx_parent, origin, dir, 3.0 * sc, 0.46, 0.24)
			VFX.spawn_shockwave_ring(vfx_parent, g_ring if is_heavy else tip, Color(1.0, 0.22, 0.02), 0.30, 3.1 * sc, 0.22)
			SFX.play(vfx_parent, "hit_heavy", -8.5, 0.78)
			return true

		"ice_shard":
			if is_c1:
				VFX.spawn_punch_thrust(vfx_parent, origin + dir * 0.25, dir, Color(0.50, 0.95, 1.0), 1.38 * sc, 0.18)
			elif is_c2:
				VFX.spawn_slash_arc(vfx_parent, front, dir, Color(0.45, 0.94, 1.0), Vector3(2.40 * sc, 0.24, 1.02), 0.20, 18.0)
				VFX.spawn_slash_arc(vfx_parent, front + Vector3(0.0, 0.14, 0.0), dir, Color(0.75, 0.98, 1.0), Vector3(2.20 * sc, 0.22, 0.94), 0.20, -18.0)
			else:
				VFX.spawn_slash_arc(vfx_parent, front, dir, Color(0.45, 0.94, 1.0), Vector3(2.50 * sc, 0.25, 1.08), 0.21, tilt)
				VFX.spawn_glacier_spikes(vfx_parent, ground_pos, dir, 3 if is_heavy else 2, 0.30)
				if is_heavy or is_c4:
					VFX.spawn_shockwave_ring(vfx_parent, g_ring, Color(0.55, 0.96, 1.0), 0.30, 3.0 * sc, 0.22)
			SFX.play(vfx_parent, "guard" if is_heavy else "dash", -10.5, 1.26)
			return true

		"ice_awaken":
			VFX.spawn_slash_arc(vfx_parent, front, dir, Color(0.68, 0.98, 1.0), Vector3(2.70 * sc, 0.26, 1.15), 0.21, tilt)
			VFX.spawn_glacier_spikes(vfx_parent, ground_pos, dir, 3, 0.32)
			if is_heavy or is_c3 or is_c4:
				VFX.spawn_shockwave_ring(vfx_parent, g_ring, Color(0.62, 0.98, 1.0), 0.32, 3.2 * sc, 0.22)
			SFX.play(vfx_parent, "guard", -9.5, 1.38)
			return true

		"light_kick":
			if is_c2:
				VFX.spawn_slash_arc(vfx_parent, front, dir, Color(1.0, 0.92, 0.26), Vector3(2.35 * sc, 0.22, 1.00), 0.18, -18.0)
			elif is_c3 or is_heavy:
				VFX.spawn_light_beam(vfx_parent, origin + dir * 0.25, origin + dir * (3.00 * sc), 0.16, 0.18)
				VFX.spawn_hit_sparks(vfx_parent, tip, Color(1.0, 0.95, 0.38), 7, 2.2 * sc, 0.18)
			else:
				VFX.spawn_light_beam(vfx_parent, origin + dir * 0.25, origin + dir * (2.60 * sc), 0.13, 0.16)
				VFX.spawn_punch_thrust(vfx_parent, origin + dir * 0.25, dir, Color(1.0, 0.90, 0.20), 1.36 * sc, 0.18)
			SFX.play(vfx_parent, "tag" if is_heavy else "dash", -10.5, 1.48)
			return true

		"light_awaken":
			VFX.spawn_light_beam(vfx_parent, origin + dir * 0.25, origin + dir * (3.20 * sc), 0.17, 0.18)
			VFX.spawn_hit_sparks(vfx_parent, tip, Color(1.0, 0.95, 0.42), 7, 2.2 * sc, 0.18)
			if is_heavy or is_dash or is_c3:
				VFX.spawn_shockwave_ring(vfx_parent, tip, Color(1.0, 0.94, 0.35), 0.26, 2.8 * sc, 0.20)
			SFX.play(vfx_parent, "special" if is_heavy else "tag", -9.5, 1.45)
			return true

		"gravity_smash":
			VFX.spawn_slash_arc(vfx_parent, front, dir, col, Vector3(2.75 * sc, 0.32, 1.18), 0.23, tilt)
			VFX.spawn_shockwave_ring(vfx_parent, g_ring if (is_heavy or is_c3 or is_c4) else tip, col, 0.34, 3.4 * sc if is_heavy else 2.8 * sc, 0.24)
			if is_heavy or is_c3:
				VFX.spawn_burst(vfx_parent, tip, col, 0.32, 2.8 * sc, 0.22)
			if is_awakened_mv and is_heavy:
				VFX.spawn_haki_lightning(vfx_parent, tip, 2.2 * sc, 4, 0.22)
			SFX.play(vfx_parent, "hit_heavy" if is_heavy else "dash", -9.0, 0.76)
			return true

		"spiral_clone":
			var n_dir: Vector3 = (dir * 0.48 + Vector3.UP).normalized() if is_launcher else dir
			var n_side: Vector3 = dir.cross(Vector3.UP).normalized()
			VFX.spawn_punch_thrust(vfx_parent, origin + dir * 0.25, n_dir, Color(1.0, 0.56, 0.14), 1.38 * sc, 0.20)
			if is_c2 or is_c3 or is_dash:
				VFX.spawn_afterimage(vfx_parent, origin + dir * 0.65 + n_side * 0.55, 0.34, 1.56, Color(1.0, 0.58, 0.16), yaw, 0.28)
				VFX.spawn_afterimage(vfx_parent, origin + dir * 0.65 - n_side * 0.55, 0.34, 1.56, Color(1.0, 0.72, 0.24), yaw, 0.28)
			elif is_c4:
				VFX.spawn_slash_arc(vfx_parent, front, dir, Color(1.0, 0.64, 0.22), Vector3(2.40 * sc, 0.25, 1.04), 0.20, 18.0)
			else:
				VFX.spawn_dust(vfx_parent, g_ring + dir * 0.4, 2)
			if is_heavy or is_dash:
				VFX.spawn_burst(vfx_parent, tip, Color(0.28, 0.84, 1.0), 0.30, 2.6 * sc, 0.22)
				VFX.spawn_shockwave_ring(vfx_parent, tip, Color(0.28, 0.84, 1.0), 0.24, 2.8 * sc, 0.20)
			SFX.play(vfx_parent, "dash", -10.5, 1.24)
			return true

		"kurama_claw":
			VFX.spawn_melee_smear(vfx_parent, front, dir, Color(1.0, 0.44, 0.06), "dragon_claw", sc * (1.25 if is_heavy else 1.12))
			VFX.spawn_haki_lightning(vfx_parent, tip, 1.9 * sc, 4 if (is_heavy or is_c3) else 3, 0.20)
			if is_c4 or is_heavy:
				VFX.spawn_shockwave_ring(vfx_parent, g_ring, Color(1.0, 0.46, 0.06), 0.30, 3.0 * sc, 0.22)
			SFX.play(vfx_parent, "special" if is_heavy else "dash", -9.5, 1.06)
			return true

		"chidori_spark":
			var ch_dir: Vector3 = (dir * 0.45 + Vector3.UP).normalized() if is_launcher else dir
			if is_c2:
				VFX.spawn_slash_arc(vfx_parent, front, dir, Color(0.35, 0.90, 1.0), Vector3(2.35 * sc, 0.22, 1.00), 0.18, 18.0)
				VFX.spawn_slash_arc(vfx_parent, front + Vector3(0.0, 0.12, 0.0), dir, Color(0.72, 0.96, 1.0), Vector3(2.15 * sc, 0.20, 0.94), 0.18, -18.0)
			else:
				VFX.spawn_punch_thrust(vfx_parent, origin + dir * 0.25, ch_dir, Color(0.30, 0.86, 1.0), 1.44 * sc, 0.20)
			VFX.spawn_lightning_bolt(vfx_parent, origin, tip + dir * (1.1 * sc), Color(0.35, 0.90, 1.0), 6, 0.19)
			if is_c4 or is_heavy:
				VFX.spawn_shockwave_ring(vfx_parent, tip, Color(0.35, 0.92, 1.0), 0.26, 2.7 * sc, 0.20)
			SFX.play(vfx_parent, "special" if is_heavy else "dash", -10.0, 1.38)
			return true

		"curse_chidori":
			VFX.spawn_slash_arc(vfx_parent, front, dir, Color(0.56, 0.26, 1.0), Vector3(2.55 * sc, 0.26, 1.10), 0.20, tilt)
			VFX.spawn_lightning_bolt(vfx_parent, origin, tip + dir * (1.2 * sc), Color(0.68, 0.32, 1.0), 7, 0.22)
			if is_heavy or is_c3:
				VFX.spawn_haki_lightning(vfx_parent, tip, 2.2 * sc, 4, 0.22)
			SFX.play(vfx_parent, "special", -9.5, 1.24)
			return true

		"raven_crow":
			VFX.spawn_slash_arc(vfx_parent, front, dir, Color(0.92, 0.14, 0.22), Vector3(2.30 * sc, 0.24, 1.00), 0.19, tilt)
			VFX.spawn_crow_swarm(vfx_parent, ground_pos, dir, 5 if (is_heavy or is_c2 or is_c3) else 3, 0.26)
			if is_c4 or is_heavy or is_launcher:
				VFX.spawn_burst(vfx_parent, tip, Color(0.14, 0.02, 0.08), 0.30, 2.6 * sc, 0.24)
				VFX.spawn_burst(vfx_parent, tip, Color(0.95, 0.14, 0.20), 0.22, 2.0 * sc, 0.20)
			SFX.play(vfx_parent, "dash", -10.5, 1.22)
			return true

		"susanoo_blade":
			var sus_lift := Vector3(0.0, 0.65, 0.0) if (origin.y - ground_pos.y) < 1.35 else Vector3.ZERO
			VFX.spawn_slash_arc(vfx_parent, front + dir * 0.35 + sus_lift, dir, Color(1.0, 0.36, 0.08), Vector3(4.8 * sc, 0.52, 1.95), 0.26, tilt)
			if is_heavy:
				VFX.spawn_flame_pillar(vfx_parent, Vector3(tip.x, ground_pos.y, tip.z), 5.2 * sc, 1.65 * sc, Color(1.0, 0.38, 0.08), 0.34)
				VFX.spawn_shockwave_ring(vfx_parent, g_ring + dir * 0.9, Color(1.0, 0.48, 0.12), 0.5, 4.8 * sc, 0.26)
			else:
				VFX.spawn_burst(vfx_parent, tip + sus_lift * 0.8, Color(1.0, 0.42, 0.10), 0.42, 3.6 * sc, 0.24)
			SFX.play(vfx_parent, "hit_heavy" if is_heavy else "special", -8.0, 0.78)
			return true

		"astra_rod":
			VFX.spawn_punch_thrust(vfx_parent, origin + dir * 0.25, dir, Color(0.68, 0.36, 1.0), 1.44 * sc, 0.20)
			if is_c2:
				VFX.spawn_slash_arc(vfx_parent, front, dir, Color(0.76, 0.42, 1.0), Vector3(2.25 * sc, 0.22, 0.98), 0.18, -18.0)
			if is_c3 or is_heavy:
				VFX.spawn_double_shell_orb(vfx_parent, tip, 1.15 * sc, Color(0.95, 0.90, 1.0), Color(0.70, 0.36, 1.0), 0.24)
			VFX.spawn_shockwave_ring(vfx_parent, tip, Color(0.72, 0.42, 1.0), 0.24, 2.8 * sc if is_heavy else 2.4 * sc, 0.20)
			SFX.play(vfx_parent, "special" if is_heavy else "dash", -10.0, 1.08)
			return true

		"rinnegan_strike":
			VFX.spawn_punch_thrust(vfx_parent, origin + dir * 0.25, dir, Color(0.78, 0.42, 1.0), 1.60 * sc, 0.22)
			if is_heavy or is_c3:
				VFX.spawn_double_shell_orb(vfx_parent, tip, 1.25 * sc, Color(0.95, 0.90, 1.0), Color(0.74, 0.36, 1.0), 0.26)
			else:
				VFX.spawn_slash_arc(vfx_parent, front, dir, Color(0.78, 0.42, 1.0), Vector3(2.45 * sc, 0.26, 1.06), 0.20, tilt)
				VFX.spawn_shockwave_ring(vfx_parent, tip, Color(0.84, 0.50, 1.0), 0.26, 2.8 * sc, 0.20)
			SFX.play(vfx_parent, "special" if is_heavy else "dash", -9.5, 0.96)
			return true

		"cyber_slash":
			VFX.spawn_slash_arc(vfx_parent, front, dir, Color(0.18, 0.94, 1.0), Vector3(2.45 * sc, 0.24, 1.05), 0.19, tilt)
			if is_c2 or is_c4:
				VFX.spawn_slash_arc(vfx_parent, front + Vector3(0.0, 0.12, 0.0), dir, Color(0.45, 0.98, 1.0), Vector3(2.25 * sc, 0.22, 0.96), 0.19, -tilt)
			if is_c3 or is_heavy:
				VFX.spawn_light_beam(vfx_parent, origin + dir * 0.30, tip + dir * (1.2 * sc), 0.11, 0.16)
				VFX.spawn_hit_sparks(vfx_parent, tip, Color(0.24, 0.96, 1.0), 6, 2.0 * sc, 0.18)
			SFX.play(vfx_parent, "tag" if is_heavy else "dash", -10.5, 1.42)
			return true

		"cyber_overdrive":
			VFX.spawn_slash_arc(vfx_parent, front, dir, Color(0.12, 1.0, 0.86), Vector3(2.70 * sc, 0.26, 1.15), 0.20, tilt)
			VFX.spawn_slash_arc(vfx_parent, front + Vector3(0.0, 0.14, 0.0), dir, Color(0.94, 0.22, 0.92), Vector3(2.45 * sc, 0.24, 1.05), 0.20, -tilt)
			if is_c3 or is_heavy or is_dash:
				VFX.spawn_hit_sparks(vfx_parent, tip, Color(0.15, 1.0, 0.92), 7, 2.2 * sc, 0.18)
			SFX.play(vfx_parent, "special" if is_heavy else "tag", -9.5, 1.46)
			return true

		_:
			return false


# ==============================================================================
# GETAMPED EPIC ACCESSORY 3-HIT X-COMBO CHAIN (X1 Stagger -> X2 Launch -> X3 Epic Finisher)
# + C -> X DERIVATIVE BRANCH (C-C-X / C-X)
# ==============================================================================
static func _epic_x3_profile(acc_id: int, is_awakened: bool, awakening_stage: int) -> Dictionary:
	match acc_id:
		CSD.AccessoryId.OP_KAIDO:
			if is_awakened and awakening_stage >= 2:
				return {
					"x1": "인수형 팔재계 횡파쇄!",
					"x2": "승룡화염 어퍼!",
					"x3": "강삼제 뇌명 내려찍기!",
					"cx": "패왕색 뇌명 올려치기!",
					"x3_break": true, "x3_proj": false, "x3_hits": 2, "x3_kbh": 14.0, "x3_kbv": 4.4, "x3_rad": 2.35, "x3_bounce": true, "x3_bounce_vy": 8.4,
				}
			elif is_awakened:
				return {
					"x1": "청룡 쌍발톱 할퀴기!",
					"x2": "청룡 용꼬리 올려치기!",
					"x3": "열식 화염 포효 강타!",
					"cx": "염운 회전 꼬리치기!",
					"x3_break": true, "x3_proj": true, "x3_hits": 1, "x3_kbh": 13.6, "x3_kbv": 5.0, "x3_rad": 2.35,
				}
			return {
				"x1": "팔재계 복부 타격 (무릎 꿇기)!",
				"x2": "대위덕 어퍼 띄우기!",
				"x3": "뇌명 철봉 내려찍기!",
				"cx": "팔재계 쇄도 올려치기!",
				"x3_break": true, "x3_proj": false, "x3_hits": 1, "x3_kbh": 14.0, "x3_kbv": 4.6, "x3_rad": 2.35, "x3_bounce": true, "x3_bounce_vy": 8.2,
			}
		CSD.AccessoryId.NARUTO_ITACHI:
			if is_awakened:
				return {
					"x1": "스사노오 토츠카 횡참!",
					"x2": "거인 토츠카 올려베기!",
					"x3": "스사노오 일도양단 내려찍기!",
					"cx": "야타의 거울 화염 반격타!",
					"x3_break": true, "x3_proj": false, "x3_hits": 1, "x3_kbh": 12.0, "x3_kbv": 5.0, "x3_rad": 4.2, "x3_bounce": true, "x3_bounce_vy": 8.4,
				}
			return {
				"x1": "만화경 환술 강참!",
				"x2": "아마테라스 흑염 띄우기!",
				"x3": "까마귀 군단 폭파 베기!",
				"cx": "환술 배후 올려베기!",
				"x3_break": false, "x3_proj": true, "x3_hits": 2, "x3_kbh": 9.8, "x3_kbv": 4.5, "x3_rad": 2.8, "x3_bounce": true, "x3_bounce_vy": 7.9,
			}
		CSD.AccessoryId.WIND_KATANA:
			return {
				"x1": "아수라 이도 X참!" if is_awakened else "삼도류 귀참 횡베기!",
				"x2": "아수라 용권 올려베기!" if is_awakened else "삼도류 용권 띄우기!",
				"x3": "아수라 마구라 발도 일섬!" if is_awakened else "일도류 사자의 노래!",
				"cx": "삼도류 도깨비 파생참!",
				"x3_break": is_awakened, "x3_proj": false, "x3_hits": 3 if is_awakened else 2, "x3_kbh": 14.5, "x3_kbv": 4.4, "x3_rad": 3.1, "x3_bounce": true, "x3_bounce_vy": 8.2,
			}
		CSD.AccessoryId.RUBBER_FIST:
			return {
				"x1": "기어5 자이언트 횡펀치!" if is_awakened else "기어3 거인 주먹 (무릎 꿇기)!",
				"x2": "니카 도넛 어퍼 띄우기!" if is_awakened else "기어3 자이언트 어퍼!",
				"x3": "태양신 자이언트 스탬프!" if is_awakened else "고무고무 쌍팔 바주카!",
				"cx": "고무고무 도끼 올려치기!",
				"x3_break": true, "x3_proj": false, "x3_hits": 1, "x3_kbh": 13.4, "x3_kbv": 4.8, "x3_rad": 2.4, "x3_bounce": true, "x3_bounce_vy": 8.5 if is_awakened else 8.3,
			}
		CSD.AccessoryId.LOL_LEESIN:
			return {
				"x1": "폭풍용 뇌전 장타!" if is_awakened else "방호 무쇠 장타 (무릎 꿇기)!",
				"x2": "폭풍 뇌룡 승룡각!" if is_awakened else "용의 승룡각 띄우기!",
				"x3": "폭풍용 낙뢰 찍기!" if is_awakened else "용의 발꿈치 바운스 킥!",
				"cx": "폭풍 돌려차기 파생!" if is_awakened else "선풍각 올려차기!",
				"x3_break": is_awakened, "x3_proj": false, "x3_hits": 2 if is_awakened else 1, "x3_kbh": 12.8, "x3_kbv": 4.8, "x3_rad": 1.68, "x3_bounce": true, "x3_bounce_vy": 8.2,
			}
		CSD.AccessoryId.LOL_YASUO:
			return {
				"x1": "어둠의 강철 찌르기!" if is_awakened else "강철 찌르기 강타!",
				"x2": "흑염 용권 올려베기!" if is_awakened else "풍신 회오리 올려베기!",
				"x3": "어둠의 인도자 흑염 회오리!" if is_awakened else "강철 폭풍 회오리 발사!",
				"cx": "질풍 역베기 파생!",
				"x3_break": is_awakened, "x3_proj": true, "x3_hits": 1, "x3_kbh": 12.2, "x3_kbv": 6.2, "x3_rad": 2.1,
			}
		CSD.AccessoryId.LOL_ZED:
			return {
				"x1": "코스믹 쌍단검 교차베기!" if is_awakened else "그림자 급소 베기!",
				"x2": "성운 올려베기!" if is_awakened else "그림자 올려베기!",
				"x3": "은하계 학살자 표식 폭발!" if is_awakened else "그림자 교차 처형참!",
				"cx": "그림자 분신 협공 베기!",
				"x3_break": false, "x3_proj": false, "x3_hits": 2, "x3_kbh": 12.4, "x3_kbv": 4.4, "x3_rad": 1.75,
			}
		CSD.AccessoryId.LOL_LUX:
			return {
				"x1": "성운 빛의 창!" if is_awakened else "빛의 지팡이 강타!",
				"x2": "천체 프리즘 폭발 띄우기!" if is_awakened else "광휘 폭발 올려치기!",
				"x3": "우주 성광 관통 빔!" if is_awakened else "프리즘 미니 레이저!",
				"cx": "별빛 구속탄 파생!",
				"x3_break": false, "x3_proj": true, "x3_hits": 1, "x3_kbh": 10.0, "x3_kbv": 4.6, "x3_rad": 2.9,
			}
		CSD.AccessoryId.RASENGAN_SCROLL:
			return {
				"x1": "구미 차크라 횡할퀴기!" if is_awakened else "분신 2연 합동 강타!",
				"x2": "미수 꼬리 올려치기!" if is_awakened else "나선 어퍼컷 띄우기!",
				"x3": "구미 차크라 파동 강타!" if is_awakened else "미니 대옥 나선환 돌진!",
				"cx": "그림자 분신 올려차기!",
				"x3_break": is_awakened, "x3_proj": is_awakened, "x3_hits": 2, "x3_kbh": 10.8, "x3_kbv": 4.5, "x3_rad": 3.0, "x3_bounce": true, "x3_bounce_vy": 8.2,
			}
		CSD.AccessoryId.LIGHTNING_CLAW:
			return {
				"x1": "주인 흑뇌전 찌르기!" if is_awakened else "치도리 뇌전 관통!",
				"x2": "흑뇌룡 어퍼컷!" if is_awakened else "뇌둔 올려베기!",
				"x3": "주인 낙뢰 내려찍기!" if is_awakened else "치도리 예창 횡섬!",
				"cx": "뇌둔 섬광 파생각!",
				"x3_break": is_awakened, "x3_proj": false, "x3_hits": 2, "x3_kbh": 10.4, "x3_kbv": 4.4, "x3_rad": 2.8,
			}
		CSD.AccessoryId.NARUTO_PAIN:
			return {
				"x1": "구도옥 흑봉 강타!" if is_awakened else "흑봉 급소 찌르기!",
				"x2": "만상천인 끌어올리기!",
				"x3": "미니 신라천정 척력 폭발!",
				"cx": "윤회안 척력 띄우기!",
				"x3_break": true, "x3_proj": false, "x3_hits": 1, "x3_kbh": 11.6, "x3_kbv": 5.0, "x3_rad": 3.2,
			}
		CSD.AccessoryId.OP_SHANKS:
			return {
				"x1": "패왕색 발도 압박 (무릎 꿇기)!",
				"x2": "적패 올려베기!",
				"x3": "패왕색 일섬 파쇄!",
				"cx": "패기 발도 올려베기!",
				"x3_break": true, "x3_proj": false, "x3_hits": 1, "x3_kbh": 13.8, "x3_kbv": 4.6, "x3_rad": 2.30,
			}
		CSD.AccessoryId.OP_LAW:
			return {
				"x1": "키코쿠 정밀 절단 (무릎 꿇기)!",
				"x2": "ROOM 텍트 지반 융기!",
				"x3": "K-ROOM 외과 충격 찌르기!" if is_awakened else "ROOM 라디오 절단!",
				"cx": "ROOM 절단 올려베기!",
				"x3_break": false, "x3_proj": false, "x3_hits": 2, "x3_kbh": 13.0, "x3_kbv": 5.2, "x3_rad": 2.25,
			}
		CSD.AccessoryId.ADMIRAL_MAGMA:
			return {
				"x1": "마그마 철권 강타!",
				"x2": "용암 분출 어퍼컷!",
				"x3": "화산 분화 내려찍기!",
				"cx": "명구 화염 올려치기!",
				"x3_break": true, "x3_proj": false, "x3_hits": 1, "x3_kbh": 11.2, "x3_kbv": 4.6, "x3_rad": 3.0,
			}
		CSD.AccessoryId.ADMIRAL_ICE:
			return {
				"x1": "아이스 사벨 횡베기!",
				"x2": "빙하 스파이크 띄우기!",
				"x3": "절대영도 빙결 강타!",
				"cx": "프로스트 빙창 올려베기!",
				"x3_break": false, "x3_proj": true, "x3_hits": 2, "x3_kbh": 9.8, "x3_kbv": 5.0, "x3_rad": 2.9,
			}
		CSD.AccessoryId.ADMIRAL_LIGHT:
			return {
				"x1": "천총운검 광속 횡참!",
				"x2": "광속 섬광 올려차기!",
				"x3": "팔척경 광선 폭격!",
				"cx": "광속 회전 발차기!",
				"x3_break": false, "x3_proj": true, "x3_hits": 2, "x3_kbh": 10.8, "x3_kbv": 4.4, "x3_rad": 2.9,
			}
		CSD.AccessoryId.GRAVITY_HAMMER:
			return {
				"x1": "중력 철퇴 횡강타!",
				"x2": "지축 붕괴 올려치기!",
				"x3": "중력 압살 내려찍기!",
				"cx": "중력 회전 올려치기!",
				"x3_break": true, "x3_proj": false, "x3_hits": 1, "x3_kbh": 11.8, "x3_kbv": 4.8, "x3_rad": 3.2,
			}
		CSD.AccessoryId.CYBER_BLADE:
			return {
				"x1": "플라즈마 횡참!",
				"x2": "사이버 레이저 올려베기!",
				"x3": "오버드라이브 검기 방출!",
				"cx": "부스터 회전 파생참!",
				"x3_break": false, "x3_proj": true, "x3_hits": 2, "x3_kbh": 10.2, "x3_kbv": 4.5, "x3_rad": 2.9,
			}
		_: # FLAME_GAUNTLET (Ace)
			return {
				"x1": "화권 횡블로우!",
				"x2": "불기둥 화염 어퍼컷!",
				"x3": "대염제 불새 화염파!" if is_awakened else "화권 폭염 발사!",
				"cx": "이글 화염 돌려차기!",
				"x3_break": is_awakened, "x3_proj": true, "x3_hits": 1, "x3_kbh": 10.6, "x3_kbv": 4.8, "x3_rad": 2.9,
			}


static func get_c_combo_chain(
	base_c_list: Array,
	acc_id: int,
	is_awakened: bool,
	awakening_stage: int,
	acc_col: Color
) -> Array:
	if base_c_list.is_empty():
		return []
	var count: int = 5 if acc_id >= 0 else base_c_list.size()
	var out: Array = []
	var fin_tmpl: Dictionary = base_c_list[base_c_list.size() - 1]
	var mid_tmpl: Dictionary = base_c_list[mini(2, base_c_list.size() - 1)]
	for step in count:
		var tmpl: Dictionary
		if step < count - 1:
			if base_c_list.size() >= 5:
				tmpl = base_c_list[clampi(step, 0, base_c_list.size() - 1)]
			elif step <= 2:
				tmpl = base_c_list[clampi(step, 0, base_c_list.size() - 1)]
			else:
				tmpl = mid_tmpl.duplicate()
				tmpl["hits"] = 1
				tmpl["active"] = 0.16
				tmpl["hitstun"] = maxf(float(tmpl.get("hitstun", 0.44)), 0.50)
		else:
			tmpl = fin_tmpl.duplicate()
		var mv: Dictionary = customize_move(tmpl, acc_id, "c", step, is_awakened, awakening_stage, acc_col)
		mv["id"] = "c%d" % (step + 1)
		if step < count - 1:
			if not bool(mv.get("opens_chase", false)) or acc_id != CSD.AccessoryId.LOL_YASUO:
				if bool(mv.get("kneel_stagger", false)):
					mv["kb_horiz"] = minf(float(mv.get("kb_horiz", 0.50)), 0.55)
				else:
					mv["kb_horiz"] = clampf(float(mv.get("kb_horiz", 0.80)), 0.50, 1.45)
				mv["kb_vert"] = 0.0
			mv["hitstun"] = maxf(float(mv.get("hitstun", 0.54)), 0.54)
			mv["causes_knockdown"] = false
		else:
			mv["kb_horiz"] = clampf(float(mv.get("kb_horiz", 13.0)), 10.5, 14.5)
			mv["kb_vert"] = clampf(float(mv.get("kb_vert", 4.8)), 4.2, 6.0)
			mv["causes_knockdown"] = true
		out.append(mv)
	return out


static func get_x_combo_chain(
	base_x_list: Array,
	acc_id: int,
	is_awakened: bool,
	awakening_stage: int,
	acc_col: Color
) -> Array:
	var tmpl: Dictionary = base_x_list[0] if not base_x_list.is_empty() else {}
	var prof: Dictionary = _epic_x3_profile(acc_id, is_awakened, awakening_stage)

	# X1: Lost Saga Kneel Stagger Starter (keeps opponent kneeling in place right in front for X2 / Z-skill confirm!)
	var x1: Dictionary = customize_move(tmpl, acc_id, "x", 0, is_awakened, awakening_stage, acc_col)
	x1["id"] = "x1"
	x1["label"] = str(prof["x1"])
	x1["damage"] = snappedf(clampf(float(x1.get("damage", 4.6)) * 0.92, 4.0, 5.2), 0.1)
	x1["windup"] = clampf(float(x1.get("windup", 0.13)), 0.09, 0.16)
	x1["active"] = 0.16
	x1["recovery"] = 0.25
	x1["kb_horiz"] = 0.50
	x1["kb_vert"] = 0.0
	x1["hitstun"] = 0.80
	x1["fighter_hit_reaction"] = "kneel"
	x1["kneel_stagger"] = true
	x1["causes_knockdown"] = false
	x1["opens_chase"] = false
	x1["spawns_projectile"] = false

	# X2: Epic Vertical Launcher (tight 0.7..1.4 horiz, 9.2..10.4 vert + opens_chase!)
	var x2_base: Dictionary = base_x_list[1] if base_x_list.size() >= 2 else tmpl
	var x2: Dictionary = customize_move(x2_base, acc_id, "x", 1, is_awakened, awakening_stage, acc_col)
	x2["id"] = "x2"
	x2["label"] = str(prof["x2"])
	x2["damage"] = snappedf(clampf(float(x2.get("damage", 5.2)), 4.5, 5.8), 0.1)
	x2["windup"] = clampf(float(x2.get("windup", 0.12)), 0.09, 0.16)
	x2["active"] = 0.20
	x2["recovery"] = 0.28
	x2["kb_horiz"] = 1.0
	x2["kb_vert"] = clampf(maxf(9.4, float(x2.get("kb_vert", 9.8))), 9.2, 10.4)
	x2["hitstun"] = maxf(0.98, float(x2.get("hitstun", 0.98)))
	x2["opens_chase"] = true

	# X3: Epic Character-Signature Finisher (10.5..14.5 knockback finisher!)
	var x3: Dictionary = customize_move(tmpl, acc_id, "x", 2, is_awakened, awakening_stage, acc_col)
	x3["id"] = "x3"
	x3["label"] = str(prof["x3"])
	var x3_hits: int = maxi(1, int(prof.get("x3_hits", 1)))
	x3["hits"] = x3_hits
	x3["damage"] = snappedf(clampf((5.6 + (0.8 if is_awakened else 0.0)) / float(x3_hits), 1.8, 6.5), 0.1)
	x3["windup"] = 0.14
	x3["active"] = 0.24 if x3_hits > 1 else 0.20
	x3["recovery"] = 0.34
	x3["kb_horiz"] = clampf(float(prof.get("x3_kbh", 13.6)), 10.5, 14.5)
	x3["kb_vert"] = float(prof.get("x3_kbv", 4.6))
	x3["hitstun"] = 0.78
	if not x3.has("melee_reach"):
		x3["radius"] = minf(float(x3.get("radius", 2.35)), float(prof.get("x3_rad", 2.35)))
	x3["opens_chase"] = false
	x3["causes_knockdown"] = true
	x3["breaks_guard"] = bool(prof.get("x3_break", false))
	x3["spawns_projectile"] = bool(prof.get("x3_proj", false))
	if bool(prof.get("x3_bounce", false)):
		x3["causes_bounce"] = true
		x3["bounce_vy"] = float(prof.get("x3_bounce_vy", 8.2))

	return [x1, x2, x3]


static func get_cx_branch_move(
	base_x: Dictionary,
	acc_id: int,
	c_step: int,
	is_awakened: bool,
	awakening_stage: int,
	acc_col: Color
) -> Dictionary:
	var prof: Dictionary = _epic_x3_profile(acc_id, is_awakened, awakening_stage)
	var mv: Dictionary = customize_move(base_x, acc_id, "x", 1, is_awakened, awakening_stage, acc_col)
	mv["id"] = "cx_branch"
	mv["label"] = str(prof["cx"])
	mv["acc_slot_kind"] = "cx_branch"
	mv["acc_step"] = c_step
	mv["damage"] = snappedf(clampf(float(mv.get("damage", 5.2)), 4.5, 6.2), 0.1)
	mv["windup"] = 0.072
	mv["active"] = 0.18
	mv["recovery"] = 0.25
	mv["kb_horiz"] = 1.0
	mv["kb_vert"] = 9.8
	mv["hitstun"] = 1.04
	mv["opens_chase"] = true
	if acc_id == CSD.AccessoryId.LOL_YASUO:
		mv["kb_vert"] = 10.4
	resolve_motion_sync(mv, acc_id, "cx_branch", is_awakened, awakening_stage)
	return mv
