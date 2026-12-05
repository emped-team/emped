extends RefCounted
## Pixel-forged VFX masks: painted pixel by pixel in code instead of shipping a fixed PNG, so each variant
## (seed) gets its own strand/grain layout and repeated hits never stamp the identical picture.
## Follows the jungwon_vfx mask spec: 0-alpha border, RGB kept white (no dark halo when mipmapped; the
## jungwon shaders tint it), crisp ~2px cel edge, alpha carries the core (jungwon vfx_air_trail reads
## m >= 0.65 as the bright core). UV.x runs tail (0) -> tip (1), the axis vfx_air_trail wipes along.
## Used through preload (no class_name: a new global class needs an editor rescan before exported runs see it).

const W := 384
const H := 48

static var _cache: Dictionary = {}


## Tapered dry-brush kinetic stroke: thin broken strands at the tail merging into a solid pointed head.
static func kinetic_stroke(variant: int) -> Texture2D:
	var key := "stroke_%d" % variant
	if not _cache.has(key):
		_cache[key] = _to_texture(_paint_stroke(variant))
	return _cache[key]


## Sand/grit streak: elongated grains, denser and longer toward the tip (faster grains travel further).
static func grain_streak(variant: int) -> Texture2D:
	var key := "grain_%d" % variant
	if not _cache.has(key):
		_cache[key] = _to_texture(_paint_grains(variant))
	return _cache[key]


static func _paint_stroke(variant: int) -> PackedFloat32Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7919 * variant + 17
	var a := PackedFloat32Array()
	a.resize(W * H)
	var bow := rng.randf_range(0.05, 0.14) * (1.0 if variant % 2 == 0 else -1.0)
	# strands: [offset across the stroke (-1..1), half width, start u, dash frequency, dash phase, u where dashes stop]
	var strands: Array[PackedFloat32Array] = []
	for i in 7:
		strands.append(PackedFloat32Array([rng.randf_range(-0.75, 0.75), rng.randf_range(0.06, 0.13), rng.randf_range(0.0, 0.40), rng.randf_range(7.0, 18.0), rng.randf() * 10.0, rng.randf_range(0.40, 0.62)]))
	var aa := 2.0 / float(H)
	for x in W:
		var u := float(x) / float(W - 1)
		# thin tail, widest around 70%, pointed tip over the last 30%
		var half := 0.78 * pow(smoothstep(0.0, 0.70, u), 0.8) * pow(clampf((1.0 - u) / 0.30, 0.0, 1.0), 0.65)
		if half <= 0.02:
			continue
		var c := bow * 4.0 * u * (1.0 - u)
		var grow := 1.0 + 1.8 * smoothstep(0.35, 0.85, u)  # strands fatten toward the head and merge
		var base := 0.35 * smoothstep(0.55, 0.85, u)  # faint fill under the head strands: gaps read as brush grain, not holes
		var aw := aa / half
		for y in H:
			var v := float(y) / float(H - 1) * 2.0 - 1.0
			var body := 1.0 - smoothstep(half - aa, half + aa, absf(v - c))
			if body <= 0.0:
				continue
			var vn := (v - c) / half
			var strand := 0.0
			for s in strands:
				if u < s[2]:
					continue
				var dash := smoothstep(s[2], s[2] + 0.04, u)
				if u < s[5]:
					var ph := fmod(u * s[3] + s[4], 1.0)
					dash *= smoothstep(0.0, 0.06, ph) * (1.0 - smoothstep(0.66, 0.74, ph))
				var hw := s[1] * grow
				strand = maxf(strand, dash * (1.0 - smoothstep(hw - aw, hw + aw, absf(vn - s[0]))))
			a[y * W + x] = body * maxf(strand, base) * (0.68 + 0.32 * (1.0 - absf(vn)))
	# broken-off flecks trailing the stroke
	for i in 7:
		_stamp(a, rng.randf_range(0.03, 0.40) * W, (0.5 + rng.randf_range(-0.28, 0.28)) * H, rng.randf_range(1.6, 3.2), rng.randf_range(1.2, 2.2), rng.randf_range(0.45, 0.80))
	return a


static func _paint_grains(variant: int) -> PackedFloat32Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = 104729 * variant + 3
	var a := PackedFloat32Array()
	a.resize(W * H)
	for i in 90:
		var u := clampf(pow(rng.randf(), 0.55), 0.03, 0.96)
		var vy := clampf(rng.randfn(0.0, 0.30), -0.80, 0.80)
		_stamp(a, u * (W - 1), (vy * 0.5 + 0.5) * (H - 1), rng.randf_range(3.0, 9.0) * (0.6 + u), rng.randf_range(0.8, 1.5), rng.randf_range(0.55, 1.0))
	return a


## Elliptical pixel stamp (rx along the travel axis, ry across), max-blended.
static func _stamp(a: PackedFloat32Array, cx: float, cy: float, rx: float, ry: float, alpha: float) -> void:
	for y in range(maxi(0, int(cy - ry) - 1), mini(H, int(cy + ry) + 2)):
		for x in range(maxi(0, int(cx - rx) - 1), mini(W, int(cx + rx) + 2)):
			var d := sqrt(pow((x - cx) / rx, 2.0) + pow((y - cy) / ry, 2.0))
			var val := alpha * (1.0 - smoothstep(0.70, 1.0, d))
			if val > a[y * W + x]:
				a[y * W + x] = val


static func _to_texture(a: PackedFloat32Array) -> Texture2D:
	var bytes := PackedByteArray()
	bytes.resize(W * H * 4)
	for y in H:
		for x in W:
			var i := y * W + x
			var edge := x == 0 or y == 0 or x == W - 1 or y == H - 1
			bytes[i * 4] = 255
			bytes[i * 4 + 1] = 255
			bytes[i * 4 + 2] = 255
			bytes[i * 4 + 3] = 0 if edge else int(clampf(a[i], 0.0, 1.0) * 255.0)
	var img := Image.create_from_data(W, H, false, Image.FORMAT_RGBA8, bytes)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)
