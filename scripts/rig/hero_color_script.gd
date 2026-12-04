class_name HeroColorScript
extends RefCounted

# Wave 12B (#16 Colorist & Look-Dev Team):
# 60-30-10 Anime Color Script & Material-Separated Palette Registry
# for all 19 Mercenaries + Modular Custom Fighter + Base Styles.
# Rules:
# - Zero raw programmer RGB (1,0,0 / 0,1,0 / 0,0,1)
# - Zero blinding pure white (>0.94 -> warm off-white <=0.92)
# - Zero mechanical pure black (<0.09 -> lifted indigo/charcoal >=0.10 so cel folds read clearly)
# - Per-hero hue-shifted cel shadow_tint, key_warm_tint, hair Angel-Ring highlight, and color-linked ink outlines.

const SURFACE_CLOTH: float = 0.0
const SURFACE_SKIN: float = 1.0
const SURFACE_HAIR: float = 2.0
const SURFACE_METAL: float = 3.0

const SKIN_SEPIA_INK := Color(0.24, 0.12, 0.10, 1.0)
const CLOTH_INDIGO_INK := Color(0.10, 0.11, 0.22, 1.0)
const CLOTH_BURGUNDY_INK := Color(0.22, 0.08, 0.10, 1.0)
const CLOTH_FOREST_INK := Color(0.09, 0.17, 0.14, 1.0)
const CLOTH_PLUM_INK := Color(0.18, 0.10, 0.21, 1.0)
const CLOTH_UMBER_INK := Color(0.23, 0.14, 0.09, 1.0)
const METAL_GUNMETAL_INK := Color(0.10, 0.12, 0.22, 1.0)

static var _merc_cache: Dictionary = {}
static var _custom_cache: Dictionary = {}
static var _challenge_cache: Dictionary = {}

static func sanitize_painterly_color(col: Color) -> Color:
	# Lift pitch-black into deep ink charcoal, tame pure white to warm gouache, and soften raw oversaturated RGB
	var r := col.r
	var g := col.g
	var b := col.b
	var max_c := maxf(r, maxf(g, b))
	var min_c := minf(r, minf(g, b))
	if max_c < 0.10:
		r = maxf(r, 0.11)
		g = maxf(g, 0.11)
		b = maxf(b, 0.14)
	elif min_c > 0.90:
		r = minf(r, 0.90)
		g = minf(g, 0.88)
		b = minf(b, 0.84)
	else:
		r = clampf(r, 0.08, 0.92)
		g = clampf(g, 0.08, 0.91)
		b = clampf(b, 0.09, 0.90)
	# Soften overly harsh programmer-RGB saturation (e.g. bright toy red/blue) toward warm anime pigment
	var spread := maxf(r, maxf(g, b)) - minf(r, minf(g, b))
	if spread > 0.56:
		var luma := r * 0.299 + g * 0.587 + b * 0.114
		var pigment := Color(clampf(luma + 0.04, 0.14, 0.86), clampf(luma + 0.02, 0.14, 0.84), clampf(luma, 0.14, 0.82))
		var mix_amt := clampf((spread - 0.56) * 0.55, 0.0, 0.26)
		r = lerpf(r, pigment.r, mix_amt)
		g = lerpf(g, pigment.g, mix_amt)
		b = lerpf(b, pigment.b, mix_amt)
	return Color(r, g, b, col.a)

static func _make_entry(d: Dictionary) -> Dictionary:
	var out: Dictionary = {
		"skin": d.get("skin", Color(0.93, 0.74, 0.60)),
		"hair": d.get("hair", Color(0.11, 0.11, 0.16)),
		"hair_highlight": d.get("hair_highlight", Color(0.62, 0.72, 0.92)),
		"primary": d.get("primary", Color(0.20, 0.40, 0.76)),
		"secondary": d.get("secondary", Color(0.15, 0.20, 0.34)),
		"pants": d.get("pants", Color(0.14, 0.17, 0.26)),
		"glove": d.get("glove", d.get("skin", Color(0.93, 0.74, 0.60))),
		"shoe": d.get("shoe", Color(0.14, 0.14, 0.20)),
		"trim": d.get("trim", Color(0.16, 0.18, 0.26)),
		"rim": d.get("rim", Color(0.74, 0.86, 0.98)),
		"shadow_tint": d.get("shadow_tint", Color(0.52, 0.48, 0.74)),
		"key_warm_tint": d.get("key_warm_tint", Color(0.98, 0.94, 0.88)),
		"sky_bounce_tint": d.get("sky_bounce_tint", Color(0.76, 0.86, 1.0)),
		"outline_ink": d.get("outline_ink", CLOTH_INDIGO_INK),
		"skin_outline_ink": d.get("skin_outline_ink", SKIN_SEPIA_INK),
		"hair_outline_ink": d.get("hair_outline_ink", CLOTH_INDIGO_INK),
		"metal_outline_ink": d.get("metal_outline_ink", METAL_GUNMETAL_INK),
		"forearm_skin": float(d.get("forearm_skin", 0.0)),
		"collar_skin": float(d.get("collar_skin", 0.0)),
		"bare_chest": bool(d.get("bare_chest", false)),
		"sss_strength": float(d.get("sss_strength", 0.24)),
		"angel_ring_strength": float(d.get("angel_ring_strength", 1.15)),
	}
	return out

static func get_mercenary_palette(acc_id: int) -> Dictionary:
	if _merc_cache.has(acc_id):
		return _merc_cache[acc_id] as Dictionary
	var entry := _build_mercenary_palette(acc_id)
	if not entry.is_empty():
		_merc_cache[acc_id] = entry
	return entry

static func _build_mercenary_palette(acc_id: int) -> Dictionary:
	match acc_id:
		CharacterStyleData.AccessoryId.FLAME_GAUNTLET:
			# Ace: 60% sun-warmed bare torso, 30% deep charcoal shorts/boots, 10% warm flame-tangerine hat/beads
			return _make_entry({
				"skin": Color(0.89, 0.67, 0.51),
				"hair": Color(0.11, 0.10, 0.14),
				"hair_highlight": Color(0.52, 0.42, 0.58),
				"primary": Color(0.89, 0.67, 0.51),
				"secondary": Color(0.86, 0.43, 0.15),
				"pants": Color(0.12, 0.12, 0.16),
				"glove": Color(0.89, 0.67, 0.51),
				"shoe": Color(0.16, 0.12, 0.11),
				"trim": Color(0.88, 0.46, 0.14),
				"rim": Color(0.95, 0.60, 0.30),
				"shadow_tint": Color(0.60, 0.46, 0.58),
				"outline_ink": SKIN_SEPIA_INK,
				"hair_outline_ink": CLOTH_BURGUNDY_INK,
				"forearm_skin": 1.0,
				"collar_skin": 1.0,
				"bare_chest": true,
			})
		CharacterStyleData.AccessoryId.CYBER_BLADE:
			# Cyber Blade: 60% tactical slate-navy, 30% steel-graphite, 10% cool cyan trim
			return _make_entry({
				"skin": Color(0.94, 0.78, 0.68),
				"hair": Color(0.13, 0.17, 0.28),
				"hair_highlight": Color(0.54, 0.80, 0.95),
				"primary": Color(0.15, 0.19, 0.29),
				"secondary": Color(0.12, 0.30, 0.42),
				"pants": Color(0.12, 0.14, 0.22),
				"glove": Color(0.14, 0.17, 0.26),
				"shoe": Color(0.12, 0.14, 0.20),
				"trim": Color(0.24, 0.74, 0.88),
				"rim": Color(0.46, 0.84, 0.96),
				"shadow_tint": Color(0.46, 0.50, 0.74),
				"outline_ink": CLOTH_INDIGO_INK,
				"hair_outline_ink": CLOTH_INDIGO_INK,
				"forearm_skin": 0.0,
			})
		CharacterStyleData.AccessoryId.GRAVITY_HAMMER:
			# Gravity Hammer: 60% rich cobalt coat, 30% deep navy/steel gloves, 10% antique gold trim
			return _make_entry({
				"skin": Color(0.89, 0.67, 0.52),
				"hair": Color(0.22, 0.40, 0.68),
				"hair_highlight": Color(0.64, 0.82, 0.98),
				"primary": Color(0.17, 0.34, 0.72),
				"secondary": Color(0.13, 0.23, 0.48),
				"pants": Color(0.11, 0.16, 0.32),
				"glove": Color(0.76, 0.80, 0.88),
				"shoe": Color(0.13, 0.22, 0.48),
				"trim": Color(0.90, 0.72, 0.26),
				"rim": Color(0.50, 0.84, 0.96),
				"shadow_tint": Color(0.48, 0.50, 0.74),
				"outline_ink": CLOTH_INDIGO_INK,
				"hair_outline_ink": CLOTH_INDIGO_INK,
				"forearm_skin": 0.0,
			})
		CharacterStyleData.AccessoryId.LIGHTNING_CLAW:
			# Sasuke: 60% warm off-white open kimono, 30% deep indigo pants/wrap, 10% muted violet rope
			return _make_entry({
				"skin": Color(0.95, 0.80, 0.70),
				"hair": Color(0.11, 0.12, 0.20),
				"hair_highlight": Color(0.50, 0.60, 0.88),
				"primary": Color(0.88, 0.87, 0.84),
				"secondary": Color(0.17, 0.20, 0.36),
				"pants": Color(0.15, 0.18, 0.32),
				"glove": Color(0.15, 0.18, 0.29),
				"shoe": Color(0.14, 0.16, 0.26),
				"trim": Color(0.46, 0.28, 0.62),
				"rim": Color(0.52, 0.78, 0.96),
				"shadow_tint": Color(0.52, 0.48, 0.72),
				"outline_ink": CLOTH_INDIGO_INK,
				"hair_outline_ink": CLOTH_INDIGO_INK,
				"forearm_skin": 0.80,
				"collar_skin": 1.0,
			})
		CharacterStyleData.AccessoryId.WIND_KATANA:
			# Zoro: 60% deep moss-forest coat, 30% charcoal trousers, 10% crimson sash + bronze-gold sword hilts
			return _make_entry({
				"skin": Color(0.89, 0.68, 0.53),
				"hair": Color(0.20, 0.52, 0.28),
				"hair_highlight": Color(0.62, 0.88, 0.56),
				"primary": Color(0.15, 0.34, 0.21),
				"secondary": Color(0.18, 0.42, 0.26),
				"pants": Color(0.13, 0.15, 0.19),
				"glove": Color(0.26, 0.19, 0.15),
				"shoe": Color(0.13, 0.13, 0.16),
				"trim": Color(0.62, 0.24, 0.24),
				"rim": Color(0.54, 0.84, 0.62),
				"shadow_tint": Color(0.45, 0.54, 0.66),
				"outline_ink": CLOTH_FOREST_INK,
				"hair_outline_ink": CLOTH_FOREST_INK,
				"forearm_skin": 0.72,
				"collar_skin": 1.0,
			})
		CharacterStyleData.AccessoryId.RUBBER_FIST:
			# Luffy: 60% warm anime vermilion vest, 30% rich denim blue shorts, 10% golden sash + straw hat
			return _make_entry({
				"skin": Color(0.92, 0.72, 0.57),
				"hair": Color(0.12, 0.11, 0.15),
				"hair_highlight": Color(0.48, 0.46, 0.60),
				"primary": Color(0.76, 0.24, 0.22),
				"secondary": Color(0.91, 0.71, 0.56),
				"pants": Color(0.21, 0.35, 0.58),
				"glove": Color(0.92, 0.72, 0.57),
				"shoe": Color(0.64, 0.46, 0.28),
				"trim": Color(0.86, 0.69, 0.26),
				"rim": Color(0.94, 0.72, 0.44),
				"shadow_tint": Color(0.56, 0.44, 0.62),
				"outline_ink": CLOTH_BURGUNDY_INK,
				"hair_outline_ink": CLOTH_INDIGO_INK,
				"forearm_skin": 1.0,
				"collar_skin": 1.0,
			})
		CharacterStyleData.AccessoryId.RASENGAN_SCROLL:
			# Naruto: 60% warm persimmon-tangerine jacket, 30% charcoal-slate shoulders/pants trim, 10% warm golden hair
			return _make_entry({
				"skin": Color(0.93, 0.74, 0.59),
				"hair": Color(0.90, 0.74, 0.28),
				"hair_highlight": Color(0.98, 0.90, 0.62),
				"primary": Color(0.84, 0.46, 0.20),
				"secondary": Color(0.14, 0.14, 0.18),
				"pants": Color(0.80, 0.42, 0.18),
				"glove": Color(0.93, 0.74, 0.59),
				"shoe": Color(0.14, 0.16, 0.23),
				"trim": Color(0.16, 0.16, 0.21),
				"rim": Color(0.94, 0.74, 0.42),
				"shadow_tint": Color(0.58, 0.43, 0.56),
				"outline_ink": CLOTH_BURGUNDY_INK,
				"hair_outline_ink": CLOTH_UMBER_INK,
				"forearm_skin": 0.0,
				"collar_skin": 0.0,
			})
		CharacterStyleData.AccessoryId.ADMIRAL_MAGMA:
			# Akainu: 60% deep crimson suit, 30% warm off-white justice coat, 10% charcoal gloves
			return _make_entry({
				"skin": Color(0.89, 0.68, 0.55),
				"hair": Color(0.11, 0.11, 0.14),
				"hair_highlight": Color(0.46, 0.40, 0.54),
				"primary": Color(0.66, 0.14, 0.16),
				"secondary": Color(0.91, 0.89, 0.85),
				"pants": Color(0.26, 0.13, 0.15),
				"glove": Color(0.13, 0.12, 0.15),
				"shoe": Color(0.12, 0.11, 0.13),
				"trim": Color(0.89, 0.87, 0.83),
				"rim": Color(0.96, 0.48, 0.26),
				"shadow_tint": Color(0.58, 0.44, 0.62),
				"outline_ink": CLOTH_BURGUNDY_INK,
				"hair_outline_ink": CLOTH_BURGUNDY_INK,
				"forearm_skin": 0.0,
			})
		CharacterStyleData.AccessoryId.ADMIRAL_ICE:
			# Aokiji: 60% marine slate navy suit, 30% warm ivory-white vest/coat, 10% frost-cerulean accent
			return _make_entry({
				"skin": Color(0.89, 0.70, 0.58),
				"hair": Color(0.11, 0.11, 0.15),
				"hair_highlight": Color(0.52, 0.72, 0.94),
				"primary": Color(0.16, 0.22, 0.39),
				"secondary": Color(0.90, 0.90, 0.92),
				"pants": Color(0.27, 0.34, 0.44),
				"glove": Color(0.89, 0.70, 0.58),
				"shoe": Color(0.19, 0.17, 0.16),
				"trim": Color(0.88, 0.90, 0.92),
				"rim": Color(0.56, 0.86, 0.96),
				"shadow_tint": Color(0.46, 0.52, 0.76),
				"outline_ink": CLOTH_INDIGO_INK,
				"hair_outline_ink": CLOTH_INDIGO_INK,
				"forearm_skin": 0.0,
			})
		CharacterStyleData.AccessoryId.ADMIRAL_LIGHT:
			# Kizaru: 60% refined ochre-amber suit, 30% warm off-white justice coat, 10% dark emerald shirt
			return _make_entry({
				"skin": Color(0.90, 0.69, 0.54),
				"hair": Color(0.12, 0.12, 0.15),
				"hair_highlight": Color(0.68, 0.62, 0.46),
				"primary": Color(0.82, 0.65, 0.24),
				"secondary": Color(0.91, 0.89, 0.84),
				"pants": Color(0.76, 0.59, 0.21),
				"glove": Color(0.90, 0.69, 0.54),
				"shoe": Color(0.88, 0.87, 0.84),
				"trim": Color(0.16, 0.30, 0.22),
				"rim": Color(0.96, 0.86, 0.46),
				"shadow_tint": Color(0.58, 0.50, 0.66),
				"outline_ink": CLOTH_UMBER_INK,
				"hair_outline_ink": CLOTH_UMBER_INK,
				"forearm_skin": 0.0,
			})
		CharacterStyleData.AccessoryId.OP_LAW:
			# Law: 60% warm gold-ochre coat, 30% charcoal-ink trim & boots, 10% denim slate jeans
			return _make_entry({
				"skin": Color(0.89, 0.68, 0.53),
				"hair": Color(0.11, 0.12, 0.16),
				"hair_highlight": Color(0.46, 0.58, 0.82),
				"primary": Color(0.86, 0.68, 0.20),
				"secondary": Color(0.13, 0.13, 0.17),
				"pants": Color(0.19, 0.29, 0.48),
				"glove": Color(0.89, 0.68, 0.53),
				"shoe": Color(0.14, 0.13, 0.16),
				"trim": Color(0.13, 0.13, 0.17),
				"rim": Color(0.46, 0.82, 0.94),
				"shadow_tint": Color(0.56, 0.50, 0.68),
				"outline_ink": CLOTH_INDIGO_INK,
				"hair_outline_ink": CLOTH_INDIGO_INK,
				"forearm_skin": 0.0,
			})
		CharacterStyleData.AccessoryId.OP_SHANKS:
			# Shanks: 60% warm off-white linen shirt, 30% charcoal cloak & brown trousers, 10% scarlet hair & sash
			return _make_entry({
				"skin": Color(0.93, 0.74, 0.60),
				"hair": Color(0.74, 0.15, 0.18),
				"hair_highlight": Color(0.96, 0.54, 0.44),
				"primary": Color(0.90, 0.88, 0.83),
				"secondary": Color(0.12, 0.12, 0.16),
				"pants": Color(0.26, 0.19, 0.15),
				"glove": Color(0.93, 0.74, 0.60),
				"shoe": Color(0.20, 0.15, 0.12),
				"trim": Color(0.72, 0.17, 0.20),
				"rim": Color(0.92, 0.36, 0.34),
				"shadow_tint": Color(0.58, 0.48, 0.64),
				"outline_ink": CLOTH_BURGUNDY_INK,
				"hair_outline_ink": CLOTH_BURGUNDY_INK,
				"forearm_skin": 0.70,
			})
		CharacterStyleData.AccessoryId.NARUTO_ITACHI:
			# Itachi: 60% lifted ink-charcoal cloak, 30% dark navy trousers, 10% crimson clouds & trim
			return _make_entry({
				"skin": Color(0.93, 0.79, 0.71),
				"hair": Color(0.10, 0.10, 0.15),
				"hair_highlight": Color(0.48, 0.38, 0.60),
				"primary": Color(0.12, 0.12, 0.16),
				"secondary": Color(0.72, 0.14, 0.16),
				"pants": Color(0.13, 0.14, 0.20),
				"glove": Color(0.88, 0.74, 0.66),
				"shoe": Color(0.13, 0.13, 0.18),
				"trim": Color(0.76, 0.14, 0.17),
				"rim": Color(0.92, 0.34, 0.32),
				"shadow_tint": Color(0.56, 0.46, 0.64),
				"outline_ink": CLOTH_BURGUNDY_INK,
				"hair_outline_ink": CLOTH_INDIGO_INK,
				"forearm_skin": 0.0,
			})
		CharacterStyleData.AccessoryId.NARUTO_PAIN:
			# Pain: 60% lifted charcoal-plum cloak, 30% crimson cloud accent, 10% burnt-orange hair
			return _make_entry({
				"skin": Color(0.91, 0.80, 0.75),
				"hair": Color(0.86, 0.40, 0.15),
				"hair_highlight": Color(1.00, 0.72, 0.44),
				"primary": Color(0.12, 0.11, 0.16),
				"secondary": Color(0.74, 0.14, 0.17),
				"pants": Color(0.12, 0.12, 0.17),
				"glove": Color(0.91, 0.80, 0.75),
				"shoe": Color(0.12, 0.12, 0.17),
				"trim": Color(0.76, 0.14, 0.17),
				"rim": Color(0.72, 0.56, 0.94),
				"shadow_tint": Color(0.52, 0.46, 0.70),
				"outline_ink": CLOTH_PLUM_INK,
				"hair_outline_ink": CLOTH_BURGUNDY_INK,
				"forearm_skin": 0.0,
			})
		CharacterStyleData.AccessoryId.LOL_YASUO:
			# Yasuo: 60% Ionian slate-indigo tunic, 30% dark leather/trousers, 10% warm bronze-steel & wind cyan
			return _make_entry({
				"skin": Color(0.90, 0.69, 0.54),
				"hair": Color(0.11, 0.12, 0.18),
				"hair_highlight": Color(0.48, 0.68, 0.88),
				"primary": Color(0.15, 0.22, 0.40),
				"secondary": Color(0.11, 0.15, 0.25),
				"pants": Color(0.12, 0.15, 0.24),
				"glove": Color(0.22, 0.17, 0.14),
				"shoe": Color(0.15, 0.13, 0.12),
				"trim": Color(0.17, 0.29, 0.44),
				"rim": Color(0.52, 0.84, 0.94),
				"shadow_tint": Color(0.46, 0.52, 0.76),
				"outline_ink": CLOTH_INDIGO_INK,
				"hair_outline_ink": CLOTH_INDIGO_INK,
				"forearm_skin": 0.72,
				"collar_skin": 0.90,
			})
		CharacterStyleData.AccessoryId.LOL_LEESIN:
			# Lee Sin: 60% martial bare torso, 30% deep crimson pants/sash, 10% warm bronze-gold dragon wraps
			return _make_entry({
				"skin": Color(0.88, 0.65, 0.48),
				"hair": Color(0.10, 0.10, 0.14),
				"hair_highlight": Color(0.48, 0.36, 0.32),
				"primary": Color(0.88, 0.65, 0.48),
				"secondary": Color(0.68, 0.15, 0.16),
				"pants": Color(0.56, 0.14, 0.16),
				"glove": Color(0.88, 0.65, 0.48),
				"shoe": Color(0.16, 0.14, 0.16),
				"trim": Color(0.62, 0.14, 0.16),
				"rim": Color(0.95, 0.62, 0.32),
				"shadow_tint": Color(0.60, 0.42, 0.50),
				"outline_ink": SKIN_SEPIA_INK,
				"hair_outline_ink": CLOTH_BURGUNDY_INK,
				"forearm_skin": 1.0,
				"collar_skin": 1.0,
				"bare_chest": true,
			})
		CharacterStyleData.AccessoryId.LOL_ZED:
			# Zed: 60% matte obsidian-slate ninja suit, 30% brushed steel armor, 10% crimson visor & trim
			return _make_entry({
				"skin": Color(0.18, 0.19, 0.25),
				"hair": Color(0.13, 0.14, 0.20),
				"hair_highlight": Color(0.46, 0.48, 0.66),
				"primary": Color(0.14, 0.15, 0.21),
				"secondary": Color(0.26, 0.29, 0.38),
				"pants": Color(0.11, 0.12, 0.18),
				"glove": Color(0.17, 0.19, 0.26),
				"shoe": Color(0.13, 0.14, 0.19),
				"trim": Color(0.22, 0.24, 0.32),
				"rim": Color(0.88, 0.28, 0.42),
				"shadow_tint": Color(0.46, 0.44, 0.68),
				"outline_ink": CLOTH_BURGUNDY_INK,
				"skin_outline_ink": CLOTH_INDIGO_INK,
				"hair_outline_ink": CLOTH_INDIGO_INK,
				"forearm_skin": 0.0,
				"sss_strength": 0.0,
			})
		CharacterStyleData.AccessoryId.LOL_LUX:
			# Lux: 60% warm ivory-silver Demacian tunic, 30% royal cobalt undersuit, 10% honey blonde & gold trim
			return _make_entry({
				"skin": Color(0.92, 0.75, 0.65),
				"hair": Color(0.94, 0.80, 0.38),
				"hair_highlight": Color(1.00, 0.95, 0.72),
				"primary": Color(0.85, 0.86, 0.90),
				"secondary": Color(0.17, 0.31, 0.66),
				"pants": Color(0.14, 0.22, 0.46),
				"glove": Color(0.84, 0.86, 0.90),
				"shoe": Color(0.86, 0.75, 0.38),
				"trim": Color(0.88, 0.72, 0.28),
				"rim": Color(0.96, 0.88, 0.56),
				"shadow_tint": Color(0.54, 0.56, 0.80),
				"outline_ink": CLOTH_INDIGO_INK,
				"hair_outline_ink": CLOTH_UMBER_INK,
				"forearm_skin": 0.35,
			})
		CharacterStyleData.AccessoryId.OP_KAIDO:
			# Kaido: 60% deep imperial plum haori, 30% charcoal-ink pants & fur cloak, 10% antique bronze-gold rope
			return _make_entry({
				"skin": Color(0.85, 0.64, 0.50),
				"hair": Color(0.10, 0.10, 0.14),
				"hair_highlight": Color(0.44, 0.38, 0.58),
				"primary": Color(0.28, 0.15, 0.38),
				"secondary": Color(0.14, 0.12, 0.18),
				"pants": Color(0.16, 0.12, 0.17),
				"glove": Color(0.80, 0.60, 0.47),
				"shoe": Color(0.13, 0.11, 0.15),
				"trim": Color(0.84, 0.64, 0.24),
				"rim": Color(0.76, 0.50, 0.94),
				"shadow_tint": Color(0.50, 0.42, 0.68),
				"outline_ink": CLOTH_PLUM_INK,
				"hair_outline_ink": CLOTH_PLUM_INK,
				"forearm_skin": 1.0,
			})
	return {}

static func get_style_fallback_palette(style_id: int, style_cfg: Dictionary) -> Dictionary:
	var main_col := sanitize_painterly_color(style_cfg.get("color", Color(0.22, 0.46, 0.84)) as Color)
	var visor_col := sanitize_painterly_color(style_cfg.get("visor_color", Color(0.84, 0.90, 0.96)) as Color)
	match style_id:
		CharacterStyleData.StyleId.BRAWLER:
			return _make_entry({
				"skin": Color(0.93, 0.74, 0.59),
				"hair": Color(0.12, 0.13, 0.19),
				"primary": main_col,
				"secondary": main_col.darkened(0.28),
				"pants": Color(0.15, 0.19, 0.29),
				"glove": Color(0.80, 0.24, 0.22),
				"shoe": Color(0.15, 0.16, 0.23),
				"trim": Color(0.14, 0.16, 0.26),
				"rim": visor_col,
				"shadow_tint": Color(0.54, 0.50, 0.74),
				"outline_ink": CLOTH_INDIGO_INK,
				"forearm_skin": 1.0,
			})
		CharacterStyleData.StyleId.SPY:
			return _make_entry({
				"skin": Color(0.93, 0.76, 0.65),
				"hair": Color(0.68, 0.75, 0.88),
				"primary": main_col,
				"secondary": main_col.darkened(0.30),
				"pants": Color(0.12, 0.14, 0.20),
				"glove": Color(0.17, 0.19, 0.25),
				"shoe": Color(0.18, 0.14, 0.20),
				"trim": Color(0.74, 0.20, 0.28),
				"rim": visor_col,
				"shadow_tint": Color(0.48, 0.50, 0.74),
				"outline_ink": CLOTH_INDIGO_INK,
				"forearm_skin": 0.0,
			})
		CharacterStyleData.StyleId.ESPER:
			return _make_entry({
				"skin": Color(0.94, 0.77, 0.66),
				"hair": Color(0.70, 0.62, 0.90),
				"primary": main_col,
				"secondary": main_col.darkened(0.28),
				"pants": Color(0.17, 0.15, 0.28),
				"glove": Color(0.29, 0.22, 0.46),
				"shoe": Color(0.19, 0.15, 0.32),
				"trim": Color(0.84, 0.68, 0.28),
				"rim": visor_col,
				"shadow_tint": Color(0.52, 0.48, 0.76),
				"outline_ink": CLOTH_PLUM_INK,
				"forearm_skin": 0.35,
			})
		CharacterStyleData.StyleId.WIND_SAMURAI:
			return _make_entry({
				"skin": Color(0.93, 0.74, 0.59),
				"hair": Color(0.12, 0.15, 0.23),
				"primary": main_col,
				"secondary": main_col.darkened(0.28),
				"pants": Color(0.13, 0.18, 0.25),
				"glove": Color(0.18, 0.29, 0.37),
				"shoe": Color(0.15, 0.23, 0.29),
				"trim": Color(0.84, 0.68, 0.26),
				"rim": visor_col,
				"shadow_tint": Color(0.48, 0.52, 0.72),
				"outline_ink": CLOTH_FOREST_INK,
				"forearm_skin": 0.0,
			})
		_:
			return _make_entry({
				"skin": Color(0.93, 0.74, 0.59),
				"hair": Color(0.14, 0.11, 0.14),
				"primary": Color(0.72, 0.18, 0.19),
				"secondary": Color(0.46, 0.14, 0.16),
				"pants": Color(0.16, 0.17, 0.23),
				"glove": Color(0.24, 0.18, 0.19),
				"shoe": Color(0.14, 0.13, 0.17),
				"trim": Color(0.17, 0.15, 0.21),
				"rim": Color(0.94, 0.68, 0.36),
				"shadow_tint": Color(0.58, 0.46, 0.62),
				"outline_ink": CLOTH_BURGUNDY_INK,
				"forearm_skin": 1.0,
			})

static func get_custom_fighter_palette(top_id: String, bottom_id: String, head_id: String = "none") -> Dictionary:
	var cache_key := "%s|%s|%s" % [top_id, bottom_id, head_id]
	if _custom_cache.has(cache_key):
		return _custom_cache[cache_key] as Dictionary

	var skin_col := Color(0.93, 0.74, 0.60)
	var hair_col := Color(0.12, 0.12, 0.17)
	var hair_hi := Color(0.48, 0.52, 0.72)
	match head_id:
		"layered_crest", "wig_male_02_layered_crest":
			hair_col = Color(0.60, 0.65, 0.76)
			hair_hi = Color(0.84, 0.88, 0.92)
		"high_ponytail", "wig_female_03_high_ponytail":
			hair_col = Color(0.24, 0.20, 0.38)
			hair_hi = Color(0.56, 0.44, 0.72)

	var pants_col := Color(0.22, 0.25, 0.31)
	var shoe_col := skin_col
	match bottom_id:
		"denim_sandals":
			pants_col = Color(0.19, 0.37, 0.68)
			shoe_col = skin_col
		"gi_pants":
			pants_col = Color(0.77, 0.76, 0.74)
			shoe_col = Color(0.16, 0.18, 0.24)
		"combat_boots":
			pants_col = Color(0.14, 0.15, 0.21)
			shoe_col = Color(0.12, 0.13, 0.18)
		"striker_pants", "outfit_male_02_brawler_vest":
			pants_col = Color(0.16, 0.18, 0.26)
			shoe_col = Color(0.14, 0.15, 0.20)
		"track_pants", "outfit_female_02_track_jacket":
			pants_col = Color(0.14, 0.17, 0.27)
			shoe_col = Color(0.15, 0.19, 0.30)

	var primary_col := skin_col
	var secondary_col := Color(0.86, 0.67, 0.53)
	var rim_col := Color(0.94, 0.76, 0.62)
	var glove_col := skin_col
	var forearm_skin := 1.0
	var collar_skin := 1.0
	var bare_chest := true
	var trim_col := pants_col
	var shadow_tint := Color(0.58, 0.46, 0.60)
	var outline_ink := SKIN_SEPIA_INK

	match top_id:
		"red_vest":
			primary_col = Color(0.84, 0.20, 0.19)
			secondary_col = Color(0.92, 0.72, 0.56)
			rim_col = Color(0.96, 0.54, 0.42)
			glove_col = skin_col
			forearm_skin = 1.0
			collar_skin = 1.0
			bare_chest = false
			trim_col = Color(0.90, 0.72, 0.24)
			shadow_tint = Color(0.60, 0.46, 0.62)
			outline_ink = CLOTH_BURGUNDY_INK
		"martial_gi":
			primary_col = Color(0.86, 0.83, 0.77)
			secondary_col = Color(0.70, 0.71, 0.75)
			rim_col = Color(0.78, 0.82, 0.88)
			glove_col = Color(0.82, 0.80, 0.75)
			forearm_skin = 0.88
			collar_skin = 1.0
			bare_chest = false
			trim_col = Color(0.15, 0.16, 0.21)
			shadow_tint = Color(0.54, 0.54, 0.76)
			outline_ink = CLOTH_INDIGO_INK
		"street_jacket":
			primary_col = Color(0.16, 0.21, 0.32)
			secondary_col = Color(0.24, 0.66, 0.86)
			rim_col = Color(0.42, 0.82, 0.94)
			glove_col = Color(0.17, 0.19, 0.25)
			forearm_skin = 0.0
			collar_skin = 0.0
			bare_chest = false
			trim_col = Color(0.28, 0.74, 0.90)
			shadow_tint = Color(0.48, 0.52, 0.74)
			outline_ink = CLOTH_INDIGO_INK
		"brawler_vest", "outfit_male_02_brawler_vest":
			primary_col = Color(0.18, 0.28, 0.50)
			secondary_col = Color(0.74, 0.20, 0.21)
			rim_col = Color(0.92, 0.72, 0.38)
			glove_col = skin_col
			forearm_skin = 1.0
			collar_skin = 1.0
			bare_chest = false
			trim_col = Color(0.85, 0.67, 0.24)
			shadow_tint = Color(0.48, 0.50, 0.74)
			outline_ink = CLOTH_INDIGO_INK
		"track_jacket", "outfit_female_02_track_jacket":
			primary_col = Color(0.16, 0.49, 0.63)
			secondary_col = Color(0.84, 0.86, 0.89)
			rim_col = Color(0.48, 0.88, 0.96)
			glove_col = skin_col
			forearm_skin = 0.0
			collar_skin = 0.0
			bare_chest = false
			trim_col = Color(0.88, 0.44, 0.24)
			shadow_tint = Color(0.48, 0.54, 0.76)
			outline_ink = CLOTH_INDIGO_INK

	var entry := _make_entry({
		"skin": skin_col,
		"hair": hair_col,
		"hair_highlight": hair_hi,
		"primary": primary_col,
		"secondary": secondary_col,
		"pants": pants_col,
		"glove": glove_col,
		"shoe": shoe_col,
		"trim": trim_col,
		"rim": rim_col,
		"shadow_tint": shadow_tint,
		"outline_ink": outline_ink,
		"hair_outline_ink": CLOTH_INDIGO_INK,
		"forearm_skin": forearm_skin,
		"collar_skin": collar_skin,
		"bare_chest": bare_chest,
	})
	_custom_cache[cache_key] = entry
	return entry

static func get_challenge_character_palette(char_id: String) -> Dictionary:
	var key := char_id.strip_edges().to_lower()
	if key == "":
		return {}
	if _challenge_cache.has(key):
		return _challenge_cache[key] as Dictionary
	var entry := _build_challenge_character_palette(key)
	if not entry.is_empty():
		_challenge_cache[key] = entry
	return entry

static func _build_challenge_character_palette(char_id: String) -> Dictionary:
	match char_id:
		"op_whitebeard":
			# Whitebeard (Edward Newgate) 60-30-10 Anime Color Script:
			# 60%: Warm off-white captain coat (#E8E4DA, <=0.92) + tanned bronze bare torso (#D9A484)
			# 30%: Deep charcoal pants/boots/bandana (#222430) + antique gold trim (#D4AF3C) + crimson sash
			# 10%: Cool off-white crescent mustache (<=0.92) + ice-cyan Gura-Gura quake rim (#C2F0FF)
			var coat_primary := Color(0.91, 0.89, 0.85)
			var skin_bronze := Color(0.85, 0.64, 0.52)
			var charcoal := Color(0.13, 0.14, 0.19)
			var gold_trim := Color(0.83, 0.69, 0.24)
			var sash_crimson := Color(0.68, 0.14, 0.16)
			var mustache_white := Color(0.90, 0.91, 0.915)
			var quake_rim := Color(0.76, 0.94, 1.0)
			var entry := _make_entry({
				"skin": skin_bronze,
				"hair": mustache_white,
				"hair_highlight": Color(0.86, 0.94, 1.0),
				"primary": skin_bronze,
				"secondary": sash_crimson,
				"pants": charcoal,
				"glove": skin_bronze,
				"shoe": Color(0.12, 0.13, 0.17),
				"trim": gold_trim,
				"rim": quake_rim,
				"shadow_tint": Color(0.46, 0.50, 0.72),
				"key_warm_tint": Color(0.99, 0.95, 0.88),
				"sky_bounce_tint": Color(0.74, 0.88, 1.0),
				"outline_ink": SKIN_SEPIA_INK,
				"skin_outline_ink": SKIN_SEPIA_INK,
				"hair_outline_ink": CLOTH_INDIGO_INK,
				"metal_outline_ink": METAL_GUNMETAL_INK,
				"forearm_skin": 1.0,
				"collar_skin": 1.0,
				"bare_chest": true,
				"sss_strength": 0.26,
				"angel_ring_strength": 1.08,
			})
			entry["coat_primary"] = coat_primary
			entry["bandana_charcoal"] = charcoal
			entry["gold_trim"] = gold_trim
			entry["sash_crimson"] = sash_crimson
			entry["mustache_white"] = mustache_white
			entry["quake_rim"] = quake_rim
			return entry
	return {}

static func classify_surface_type(node_name: String, ancestor_names: String, mat_albedo: Color, has_metal_hint: bool = false) -> float:
	var combined := (ancestor_names + " " + node_name).to_lower()
	# 1. Hair takes precedence if inside hair group or hair keyword (before "spike")
	if combined.contains("hair") or combined.contains("wig") or combined.contains("crest") or combined.contains("styleornaments") or combined.contains("mane") or combined.contains("bang") or combined.contains("ponytail") or combined.contains("topknot") or combined.contains("braid") or combined.contains("sideburn") or combined.contains("mustache") or combined.contains("brow"):
		return SURFACE_HAIR
	# 2. Explicit Skin parts
	if combined.contains("skin") or combined.contains("neck") or combined.contains("sternum") or combined.contains("barechest") or combined.contains("bare_chest") or combined.contains("face") or combined.contains("ear"):
		return SURFACE_SKIN
	# 3. Non-metallic organic props (wooden sword, straw hat, cloth grips/wraps) stay matte
	if combined.contains("wooden") or combined.contains("bokken") or combined.contains("straw") or combined.contains("grip") or combined.contains("wrap"):
		return SURFACE_CLOTH
	# 4. Metal / Armor / Blades / Jewels
	if has_metal_hint or combined.contains("blade") or combined.contains("sword") or combined.contains("katana") or combined.contains("kanabo") or combined.contains("naginata") or combined.contains("bisento") or combined.contains("murakumogiri") or combined.contains("epaulette") or combined.contains("clasp") or combined.contains("steel") or combined.contains("metal") or combined.contains("gold") or combined.contains("brass") or combined.contains("silver") or combined.contains("armor") or combined.contains("pauldron") or combined.contains("gauntlet") or combined.contains("plate") or combined.contains("rivet") or combined.contains("buckle") or combined.contains("visor") or combined.contains("guard") or combined.contains("tsuba") or combined.contains("tiara") or combined.contains("crown") or combined.contains("shuriken") or combined.contains("kunai") or combined.contains("pipe") or combined.contains("horn") or combined.contains("claw") or combined.contains("hammer"):
		return SURFACE_METAL
	# Check warm skin tone fallback for unlabeled bare skin sub-meshes
	var rg := mat_albedo.r - mat_albedo.g
	var gb := mat_albedo.g - mat_albedo.b
	if rg > 0.11 and rg < 0.36 and gb > 0.05 and gb < 0.26 and mat_albedo.r > 0.68 and mat_albedo.b > 0.34:
		if not combined.contains("hat") and not combined.contains("straw") and not combined.contains("wood") and not combined.contains("sandal") and not combined.contains("band"):
			return SURFACE_SKIN
	return SURFACE_CLOTH

static func pick_outline_ink_for_color(albedo: Color, surface_type: float, palette: Dictionary = {}) -> Color:
	if absf(surface_type - SURFACE_SKIN) < 0.35:
		if albedo.r < 0.35 and albedo.b >= albedo.r:
			return CLOTH_INDIGO_INK
		return palette.get("skin_outline_ink", SKIN_SEPIA_INK) as Color
	if absf(surface_type - SURFACE_METAL) < 0.35:
		# Gold / brass armor gets warm dark bronze ink; steel / silver gets deep gunmetal indigo
		if albedo.r > 0.65 and albedo.g > 0.45 and albedo.b < 0.40:
			return CLOTH_UMBER_INK
		return palette.get("metal_outline_ink", METAL_GUNMETAL_INK) as Color
	if absf(surface_type - SURFACE_HAIR) < 0.35:
		if albedo.r > albedo.b + 0.25 and albedo.g > 0.52:
			return CLOTH_UMBER_INK
		if albedo.r > albedo.g + 0.25 and albedo.r > 0.48:
			return CLOTH_BURGUNDY_INK
		if albedo.g > albedo.r + 0.10 and albedo.g > albedo.b + 0.05:
			return CLOTH_FOREST_INK
		return palette.get("hair_outline_ink", CLOTH_INDIGO_INK) as Color

	# Cloth ink matched directly to the cloth hue
	if albedo.r > albedo.b + 0.18 and albedo.r > albedo.g + 0.08:
		return CLOTH_BURGUNDY_INK
	if albedo.r > 0.55 and albedo.g > 0.42 and albedo.b < 0.38:
		return CLOTH_UMBER_INK
	if albedo.g > albedo.r + 0.08 and albedo.g > albedo.b + 0.04:
		return CLOTH_FOREST_INK
	if albedo.b > albedo.g + 0.10 and albedo.r > albedo.g + 0.05:
		return CLOTH_PLUM_INK
	if albedo.b > albedo.r + 0.04 or (albedo.r > 0.72 and albedo.g > 0.72 and albedo.b > 0.70):
		return CLOTH_INDIGO_INK
	return palette.get("outline_ink", CLOTH_INDIGO_INK) as Color
