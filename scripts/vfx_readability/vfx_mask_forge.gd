extends RefCounted
## Pixel-forged reach masks: painted pixel by pixel in code (no shipped PNG), in jungwon_vfx's vocabulary.
## Only the low grit puff lives here now; the pressure rings are drawn analytically by
## shaders/vfx_reach_pressure.gdshader (mode 0) so they stay crisp at any camera distance.
## Grit puff = a low scalloped dust mound sitting on the floor, HOLLOW like Jungwon's dust: a lit ridge band along
## the top contour carries the read, the body inside is faint, and there is no outline along the floor.
## Each variant (seed) gets its own lump layout so repeated hits never stamp the identical picture.
## Channels (read as data by the shader, never shown as colour):
##   A = coverage (1px AA, 0 on the border)
##   R = tone: 0 dark keyline, 0.3 shade, 0.55 body, 0.82 lit ridge
##   G = erosion order: low erodes first. Thin lumps and edges go first, the thick heart last.
##   B = alpha weight: ~0.4 hollow body, 1.0 lit ridge / keyline (the shader multiplies alpha_max by it)
## Used through preload (no class_name: a new global class needs an editor rescan before exported runs see it).

const PUFF_W := 128
const PUFF_H := 36  # aspect 0.28: a 0.58 m wide puff stays 0.16 m tall (under the shin line)
const PUFF_VARIANTS := 4  # forged once at prewarm (~6 ms each)

static var _cache: Dictionary = {}


## Low dust puff: bottom row = floor, +x = travel direction (the shader flips it for leftward travel).
static func grit_puff(variant: int) -> Texture2D:
	var key := "puff_%d" % variant
	if not _cache.has(key):
		_cache[key] = _to_texture(_paint_puff(variant), PUFF_W, PUFF_H)
	return _cache[key]


static func _paint_puff(variant: int) -> Array[PackedFloat32Array]:
	var rng := RandomNumberGenerator.new()
	rng.seed = 104729 * variant + 3
	var n := PUFF_W * PUFF_H
	var cov := PackedFloat32Array()
	cov.resize(n)
	var tone := PackedFloat32Array()
	tone.resize(n)
	tone.fill(0.5)
	var ordr := PackedFloat32Array()
	ordr.resize(n)
	var wgt := PackedFloat32Array()
	wgt.resize(n)
	var base_y := PUFF_H - 2.0
	# lumps swell toward the front (kicked forward); the lump count, crest position and trailing wisps vary per
	# variant, so the four puffs read as four different handfuls of sand
	var blobs: Array[PackedFloat32Array] = []
	var nb := 5 + variant % 3
	var crest := rng.randf_range(0.55, 0.78)
	for i in nb:
		var f := clampf((float(i) + rng.randf_range(-0.25, 0.25)) / float(nb - 1), 0.0, 1.0)
		var prof := clampf(1.0 - absf(f - crest) / maxf(crest, 1.0 - crest), 0.0, 1.0)
		prof = sin(0.5 * PI * prof)
		var rb := PUFF_H * lerpf(0.10, 0.36, prof) * rng.randf_range(0.82, 1.12)
		blobs.append(PackedFloat32Array([PUFF_W * lerpf(0.16, 0.86, f), base_y - rb * lerpf(0.25, 0.62, prof), rb, rng.randf()]))
	for j in 3:
		var host: PackedFloat32Array = blobs[1 + rng.randi_range(0, nb - 2)]
		var a := rng.randf_range(0.35, 1.25)
		blobs.append(PackedFloat32Array([host[0] + host[2] * 0.80 * cos(a), host[1] - host[2] * 0.80 * sin(a), host[2] * rng.randf_range(0.42, 0.60), rng.randf()]))
	if rng.randf() < 0.7:
		blobs.append(PackedFloat32Array([PUFF_W * rng.randf_range(0.05, 0.10), base_y - PUFF_H * 0.06, PUFF_H * rng.randf_range(0.05, 0.08), rng.randf() * 0.3]))
	var x0 := float(PUFF_W)
	var x1 := 0.0
	var y0 := float(PUFF_H)
	for b in blobs:
		x0 = minf(x0, b[0] - b[2])
		x1 = maxf(x1, b[0] + b[2])
		y0 = minf(y0, b[1] - b[2])
	var bx0 := maxi(1, int(x0) - 3)
	var bx1 := mini(PUFF_W - 1, int(x1) + 4)
	var by0 := maxi(1, int(y0) - 3)
	var bw := bx1 - bx0
	var bh := PUFF_H - 1 - by0
	# pass 1: smooth-union distance field over the bounding box
	var sdf := PackedFloat32Array()
	sdf.resize(bw * bh)
	var near := PackedInt32Array()
	near.resize(bw * bh)
	var sk := 2.2  # small smooth-union radius: lumps stay legible as scallops
	for yy in bh:
		var py := by0 + yy + 0.5
		for xx in bw:
			var pxx := bx0 + xx + 0.5
			var sd := 1e9
			var bd := 1e9
			var bi := 0
			for k in blobs.size():
				var bk: PackedFloat32Array = blobs[k]
				var d := sqrt((pxx - bk[0]) * (pxx - bk[0]) + (py - bk[1]) * (py - bk[1])) - bk[2]
				if d < bd:
					bd = d
					bi = k
				var hh := maxf(sk - absf(sd - d), 0.0) / sk
				sd = minf(sd, d) - hh * hh * sk * 0.25
			sdf[yy * bw + xx] = sd
			near[yy * bw + xx] = bi
	# pass 2: the top contour (where the shape faces up/back) gets a lit ridge band + a thin dark keyline above it;
	# the inside stays a faint hollow body; the floor side gets neither (it melts into the floor, no outline)
	var kw := 1.8
	var ridge := 4.5
	for yy in bh:
		var y := by0 + yy
		var py := y + 0.5
		var ground := 1.0 - smoothstep(base_y - 3.0, base_y + 0.5, py)
		for xx in bw:
			var sd := sdf[yy * bw + xx]
			if sd > kw + 0.5:
				continue
			# "faces up": the field 5px above is outside the shape
			var up_out := _sdf_at(sdf, bw, bh, xx - 1, yy - 5) > -0.5
			var c_body := (1.0 - smoothstep(-0.5, 0.5, sd)) * ground
			var c_all := (1.0 - smoothstep(kw - 0.5, kw + 0.5, sd)) * ground if up_out else c_body
			if c_all <= 0.0:
				continue
			var in_ridge := up_out and sd > -ridge
			var t := 0.82 if in_ridge else (0.30 if _sdf_at(sdf, bw, bh, xx + 2, yy + 3) > -0.5 else 0.55)
			var b: PackedFloat32Array = blobs[near[yy * bw + xx]]
			var i := y * PUFF_W + bx0 + xx
			cov[i] = c_all
			tone[i] = t * (c_body / c_all)
			wgt[i] = 1.0 if (in_ridge or c_body < c_all) else 0.42 * (0.55 + 0.45 * ground)
			ordr[i] = clampf(0.22 + 0.44 * b[3] + 0.34 * clampf(-sd / 8.0, 0.0, 1.0), 0.0, 1.0)
	return [cov, tone, ordr, wgt]


static func _sdf_at(sdf: PackedFloat32Array, bw: int, bh: int, x: int, y: int) -> float:
	if x < 0 or y < 0 or x >= bw or y >= bh:
		return 99.0
	return sdf[y * bw + x]


static func _to_texture(ch: Array[PackedFloat32Array], w: int, h: int) -> Texture2D:
	var cov := ch[0]
	var tone := ch[1]
	var ordr := ch[2]
	var wgt := ch[3]
	var bytes := PackedByteArray()
	bytes.resize(w * h * 4)
	for y in h:
		for x in w:
			var i := y * w + x
			var edge := x == 0 or y == 0 or x == w - 1 or y == h - 1
			bytes[i * 4] = int(clampf(tone[i], 0.0, 1.0) * 255.0)
			bytes[i * 4 + 1] = int(clampf(ordr[i], 0.0, 1.0) * 255.0)
			bytes[i * 4 + 2] = int(clampf(wgt[i], 0.0, 1.0) * 255.0)
			bytes[i * 4 + 3] = 0 if edge else int(clampf(cov[i], 0.0, 1.0) * 255.0)
	var img := Image.create_from_data(w, h, false, Image.FORMAT_RGBA8, bytes)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)
