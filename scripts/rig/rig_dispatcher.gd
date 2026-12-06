extends RefCounted

# Central dispatcher for EMPED crossover accessories (19x) and awakening
# transformation forms (including Kaido's 2-stage Awakening:
# Stage 1 `drake_dragon` Full Azure Dragon -> Stage 2 `drake_hybrid` Azure Dragon Hybrid).

const CSD := preload("res://scripts/character_style_data.gd")
const MB := preload("res://scripts/rig/rig_mesh_builder.gd")

const AWK_KAIDO_DRAGON := preload("res://scripts/rig/awakening_kaido_dragon.gd")
const AWK_KAIDO_HYBRID := preload("res://scripts/rig/awakening_kaido_hybrid.gd")
const AWK_SUSANOO := preload("res://scripts/rig/awakening_susanoo.gd")
const AWK_NARUTO := preload("res://scripts/rig/awakening_naruto.gd")
const AWK_ONEPIECE := preload("res://scripts/rig/awakening_onepiece.gd")
const AWK_LOL := preload("res://scripts/rig/awakening_lol.gd")

const ACC_OP_STRAWHAT := preload("res://scripts/rig/acc_onepiece_strawhat.gd")
const ACC_OP_EMPEROR := preload("res://scripts/rig/acc_onepiece_emperor.gd")
const ACC_NARUTO := preload("res://scripts/rig/acc_naruto.gd")
const ACC_LOL_CLASSIC := preload("res://scripts/rig/acc_lol_classic.gd")


static func build_awakening(
	root: Node3D,
	rig: Node,
	form_id: String,
	accent_col: Color,
	accessory_id: int = -1
) -> Dictionary:
	var result: Dictionary = {}
	match form_id:
		"drake_dragon":
			result = AWK_KAIDO_DRAGON.build(root, rig, form_id, accent_col, accessory_id)
		"drake_hybrid":
			result = AWK_KAIDO_HYBRID.build(root, rig, form_id, accent_col, accessory_id)
		"susanoo":
			result = AWK_SUSANOO.build(root, rig, form_id, accent_col, accessory_id)
		"kurama_9tails", "curse_mark", "rinnegan_six":
			result = AWK_NARUTO.build(root, rig, form_id, accent_col, accessory_id)
		"haki_emperor":
			if accessory_id == CSD.AccessoryId.LIGHTNING_CLAW or accessory_id == CSD.AccessoryId.NARUTO_PAIN:
				result = AWK_NARUTO.build(root, rig, form_id, accent_col, accessory_id)
			elif accessory_id == CSD.AccessoryId.CYBER_BLADE:
				result = AWK_LOL.build(root, rig, form_id, accent_col, accessory_id)
			else:
				result = AWK_ONEPIECE.build(root, rig, form_id, accent_col, accessory_id)
		"gear5_nika", "admiral_logia":
			if accessory_id == CSD.AccessoryId.CYBER_BLADE:
				result = AWK_LOL.build(root, rig, form_id, accent_col, accessory_id)
			else:
				result = AWK_ONEPIECE.build(root, rig, form_id, accent_col, accessory_id)
		"lol_ascended":
			result = AWK_LOL.build(root, rig, form_id, accent_col, accessory_id)
		_:
			if accessory_id == CSD.AccessoryId.NARUTO_ITACHI:
				result = AWK_SUSANOO.build(root, rig, form_id, accent_col, accessory_id)
			elif accessory_id == CSD.AccessoryId.OP_KAIDO:
				result = AWK_KAIDO_DRAGON.build(root, rig, form_id, accent_col, accessory_id)
			elif accessory_id == CSD.AccessoryId.RASENGAN_SCROLL or accessory_id == CSD.AccessoryId.LIGHTNING_CLAW or accessory_id == CSD.AccessoryId.NARUTO_PAIN:
				result = AWK_NARUTO.build(root, rig, form_id, accent_col, accessory_id)
			elif accessory_id in [CSD.AccessoryId.LOL_YASUO, CSD.AccessoryId.LOL_LEESIN, CSD.AccessoryId.LOL_ZED, CSD.AccessoryId.LOL_LUX, CSD.AccessoryId.CYBER_BLADE]:
				result = AWK_LOL.build(root, rig, form_id, accent_col, accessory_id)
			else:
				result = AWK_ONEPIECE.build(root, rig, form_id, accent_col, accessory_id)

	return _ensure_awakening_defaults(result)


static func build_accessory(acc_id: int, color: Color, sockets: Dictionary) -> bool:
	var prev_shared := MB._shared_mat_mode
	MB._shared_mat_mode = true
	var ok := false
	if ACC_OP_STRAWHAT.build(acc_id, color, sockets):
		ok = true
	elif ACC_OP_EMPEROR.build(acc_id, color, sockets):
		ok = true
	elif ACC_NARUTO.build(acc_id, color, sockets):
		ok = true
	elif ACC_LOL_CLASSIC.build(acc_id, color, sockets):
		ok = true
	MB._shared_mat_mode = prev_shared
	return ok


static func get_stage2_awakening_info(acc_id: int) -> Dictionary:
	match acc_id:
		CSD.AccessoryId.OP_KAIDO:
			return {
				"form": "drake_hybrid",
				"title": "최종 각성 · 청룡 인수형!!",
				"color": Color(0.58, 0.18, 0.98),
				"scale": 1.32,
				"atk_mult": 1.38,
				"spd_mult": 1.24,
				"duration": 16.0,
			}
	return {}


static func _ensure_awakening_defaults(raw: Dictionary) -> Dictionary:
	var out: Dictionary = raw.duplicate(false)
	if not out.has("hide_human_body"):
		out["hide_human_body"] = false
	if not out.has("replace_human_visual"):
		out["replace_human_visual"] = false
	if not out.has("rig_scale"):
		out["rig_scale"] = 1.0
	if not out.has("hover_y"):
		out["hover_y"] = 0.0
	if not out.has("chains"):
		out["chains"] = []
	if not out.has("orbiters"):
		out["orbiters"] = []
	if not out.has("anim_parts"):
		out["anim_parts"] = {}
	if not out.has("palette"):
		out["palette"] = {}
	if not out.has("custom_animate"):
		out["custom_animate"] = Callable()
	return out
