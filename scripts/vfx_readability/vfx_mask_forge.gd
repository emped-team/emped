extends RefCounted
## Pixel-forged reach masks: painted pixel by pixel in code (no shipped PNG), in jungwon_vfx's vocabulary --
## hollow kinetic rings (one dominant broken arc + outer hairline arcs, centre >= 62% clear, needle-tapered ends)
## and low grit puffs (a scalloped, cel-shaded dust mound + dark grit chips). Each variant (seed) gets its own layout so repeated
## hits never stamp the identical picture. Rings are only ever scaled uniformly, so nothing gets stretched.
## Channels (read as data by shaders/vfx_reach_pressure.gdshader, never shown as colour):
##   A = coverage (1px AA, 0 on the border)
##   R = tone: 0 dark keyline / grit, 0.5 body, 1 bright core (core only on the thick part: no whiteout)
##   G = erosion order: low erodes first. Hairlines and stroke edges go first, the thick heart of each chunk last,
##       so a mark thins and breaks into pieces instead of fading like plastic film.
## Used through preload (no class_name: a new global class needs an editor rescan before exported runs see it).

const RING := 128
const PUFF_W := 160
const PUFF_H := 56
const RING_VARIANTS := 3  # forged once at prewarm (~10 ms each); per-spawn spin adds the rest of the variety
const PUFF_VARIANTS := 2
const RING_RADIUS := 0.80  # main arc radius as a fraction of the half size (quad size = 2 * radius_m / RING_RADIUS)

static var _cache: Dictionary = {}


## Hollow pressure ring. Rendered on a plane facing the travel direction.
static func pressure_ring(variant: int) -> Texture2D:
	var key := "ring_%d" % variant
	if not _cache.has(key):
		_cache[key] = _to_texture(_paint_ring(variant), RING, RING)
	return _cache[key]


## Low dust/grit puff: bottom row = floor, +x = travel direction (the shader flips it for leftward travel).
static func grit_puff(variant: int) -> Texture2D:
	var key := "puff_%d" % variant
	if not _cache.has(key):
		_cache[key] = _to_texture(_paint_puff(variant), PUFF_W, PUFF_H)
	return _cache[key]


## Needle taper along an arc/chip: 0 at both ends, 1 at `peak` (asymmetric), `sharp` > 1 = longer needle ends.
static func _taper(s: float, peak: float, sharp: float) -> float:
	var u := 0.5 * s / peak if s < peak else 0.5 + 0.5 * (s - peak) / (1.0 - peak)
	return pow(sin(PI * clampf(u, 0.0, 1.0)), sharp)


static func _hash(v: float) -> float:
	var h := sin(v * 12.9898 + 78.233) * 43758.5453
	return h - floorf(h)


static func _paint_ring(variant: int) -> Array[PackedFloat32Array]:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7919 * variant + 101
	var cov := PackedFloat32Array()
	cov.resize(RING * RING)
	var tone := PackedFloat32Array()
	tone.resize(RING * RING)
	tone.fill(0.5)
	var ordr := PackedFloat32Array()
	ordr.resize(RING * RING)
	var h := RING * 0.5
	var px := 1.0 / h
	var kw := 1.4 * px  # dark keyline under the main arcs: value contrast on sandstone and sky alike
	# arc = [radius, half thickness, start angle, span, taper peak, taper sharpness, keyline 0/1, core strength,
	#        erosion base, erosion range, chunks, chunk seed]
	var arcs: Array[PackedFloat32Array] = []
	var a0 := rng.randf() * TAU
	var span_a := rng.randf_range(0.98, 1.18) * PI
	var gap_1 := rng.randf_range(0.10, 0.20) * PI
	var span_b := TAU - span_a - gap_1 - rng.randf_range(0.14, 0.26) * PI
	arcs.append(PackedFloat32Array([RING_RADIUS, 0.060, a0, span_a, rng.randf_range(0.28, 0.42), 0.75, 1.0, 1.0, 0.34, 0.60, 3.0, rng.randf() * 50.0]))
	arcs.append(PackedFloat32Array([RING_RADIUS + rng.randf_range(-0.012, 0.012), 0.044, a0 + span_a + gap_1, span_b, rng.randf_range(0.55, 0.70), 0.85, 1.0, 0.7, 0.28, 0.52, 2.0, rng.randf() * 50.0]))
	# outer hairlines shearing off the thick side (wind past the ring)
	for i in 3:
		arcs.append(PackedFloat32Array([rng.randf_range(0.875, 0.95), rng.randf_range(0.010, 0.015), a0 + rng.randf_range(-0.05, 0.85) * span_a, rng.randf_range(0.16, 0.40) * PI, rng.randf_range(0.30, 0.70), 1.2, 0.0, 0.35, 0.03, 0.30, 1.0, rng.randf() * 50.0]))
	# one inner hairline (stays outside 0.66 so the centre keeps >= 62% clear)
	arcs.append(PackedFloat32Array([rng.randf_range(0.68, 0.71), 0.010, a0 + span_a + gap_1 + rng.randf_range(0.0, 0.5) * span_b, rng.randf_range(0.18, 0.32) * PI, 0.5, 1.2, 0.0, 0.25, 0.02, 0.24, 1.0, 0.0]))
	# only walk the annulus the arcs can touch (two x spans per row): the hollow centre costs nothing
	var r_lo := 1.0
	var r_hi := 0.0
	for a in arcs:
		r_lo = minf(r_lo, a[0] - a[1] - kw - px)
		r_hi = minf(0.99, maxf(r_hi, a[0] + a[1] + kw + px))
	for y in range(1, RING - 1):
		var dy := (y + 0.5 - h) * px
		if absf(dy) >= r_hi:
			continue
		var xo := sqrt(r_hi * r_hi - dy * dy) / px
		var xi := sqrt(maxf(0.0, r_lo * r_lo - dy * dy)) / px
		var xs: Array[int] = []
		for x in range(maxi(1, int(h - xo) - 1), int(h - xi) + 2):
			xs.append(x)
		for x in range(maxi(int(h - xi) + 2, int(h + xi) - 1), mini(RING - 1, int(h + xo) + 2)):
			xs.append(x)
		for x in xs:
			var dx := (x + 0.5 - h) * px
			var r := sqrt(dx * dx + dy * dy)
			if r < r_lo or r > r_hi:
				continue
			var th := atan2(dy, dx)
			var best_c := 0.0
			var best_t := 0.5
			var best_o := 0.0
			for a in arcs:
				var dist := absf(r - a[0])
				if dist > a[1] + a[6] * kw + px:
					continue
				var s := fposmod(th - a[2], TAU) / a[3]
				if s >= 1.0:
					continue
				var w := _taper(s, a[4], a[5])
				var t := a[1] * w
				if t < 0.2 * px:
					continue
				var c_stroke := 1.0 - smoothstep(t - 0.5 * px, t + 0.5 * px, dist)
				var c_all := c_stroke
				if a[6] > 0.0:
					c_all = 1.0 - smoothstep(t + kw - 0.5 * px, t + kw + 0.5 * px, dist)
				if c_all <= best_c:
					continue
				var core := (1.0 - smoothstep(0.15, 0.55, dist / t)) * smoothstep(0.45, 0.85, w) * a[7]
				var tone_stroke := 0.5 + 0.5 * core
				best_t = tone_stroke * (c_stroke / c_all) if a[6] > 0.0 else tone_stroke
				var ch := floorf(s * a[10])
				var in_ch := s * a[10] - ch
				var o := a[8] + a[9] * (0.50 * _hash(ch + a[11]) + 0.38 * w + 0.12 * in_ch) - 0.28 * pow(dist / (t + a[6] * kw + 0.0001), 2.0)
				best_o = clampf(o, 0.0, 1.0)
				best_c = c_all
			if best_c > 0.0:
				var i := y * RING + x
				cov[i] = best_c
				tone[i] = best_t
				ordr[i] = best_o
	return [cov, tone, ordr]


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
	var base_y := PUFF_H - 2.5
	# low scalloped dust mound sitting on the floor: lumps swell toward the front (kicked forward), small bumps
	# on the top contour, two detached trailing puffs behind. Flat bottom = it touches the floor.
	var blobs: Array[PackedFloat32Array] = []
	var nb := 7
	for i in nb:
		var f := clampf((float(i) + rng.randf_range(-0.2, 0.2)) / float(nb - 1), 0.0, 1.0)
		var prof := sin(PI * clampf(pow(f, 1.35) * 0.92 + 0.04, 0.0, 1.0))
		var rb := PUFF_H * lerpf(0.09, 0.30, prof) * rng.randf_range(0.88, 1.10)
		blobs.append(PackedFloat32Array([PUFF_W * lerpf(0.20, 0.82, f), base_y - rb * lerpf(0.30, 0.68, prof), rb, rng.randf()]))
	for j in 5:
		var host: PackedFloat32Array = blobs[2 + j % 4]
		var a := rng.randf_range(0.30, 1.30)
		blobs.append(PackedFloat32Array([host[0] + host[2] * 0.82 * cos(a), host[1] - host[2] * 0.82 * sin(a), host[2] * rng.randf_range(0.45, 0.62), rng.randf()]))
	blobs.append(PackedFloat32Array([PUFF_W * 0.11, base_y - PUFF_H * 0.08, PUFF_H * 0.075, rng.randf() * 0.4]))
	blobs.append(PackedFloat32Array([PUFF_W * 0.045, base_y - PUFF_H * 0.05, PUFF_H * 0.05, rng.randf() * 0.3]))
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
	var sk := 2.5  # small smooth-union radius: lumps stay legible as scallops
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
	# pass 2: cel tones from the SHAPE (not per lump): a lit cap where the contour faces up-back, a shaded band
	# along the underside/front, body in between; thin dark keyline outside
	var kw := 1.4
	var lx := -3
	var ly := -4
	for yy in bh:
		var y := by0 + yy
		var py := y + 0.5
		var ground := 1.0 - smoothstep(base_y - 1.5, base_y + 0.5, py)
		for xx in bw:
			var sd := sdf[yy * bw + xx]
			if sd > kw + 0.5:
				continue
			var c_body := (1.0 - smoothstep(-0.5, 0.5, sd)) * ground
			var c_all := (1.0 - smoothstep(kw - 0.5, kw + 0.5, sd)) * ground
			if c_all <= 0.0:
				continue
			var lit := _sdf_at(sdf, bw, bh, xx + lx, yy + ly) > -0.5
			var shade := _sdf_at(sdf, bw, bh, xx - lx, yy - ly) > -0.5
			var t := 0.82 if lit else (0.30 if shade else 0.55)
			var b: PackedFloat32Array = blobs[near[yy * bw + xx]]
			var i := y * PUFF_W + bx0 + xx
			cov[i] = c_all
			tone[i] = t * (c_body / c_all)
			ordr[i] = clampf(0.26 + 0.44 * b[3] + 0.34 * clampf(-sd / 9.0, 0.0, 1.0), 0.0, 1.0)
	# grit chips flicked forward-up off the mound (mostly dark: they read on light sand, the dust reads on dark)
	for i in 7:
		var ang := -rng.randf_range(0.15, 0.80)
		_stamp_chip(cov, tone, ordr, PUFF_W * rng.randf_range(0.52, 0.94), base_y - PUFF_H * rng.randf_range(0.45, 0.80), ang, rng.randf_range(5.0, 8.5), rng.randf_range(1.6, 2.3), 0.0 if i < 5 else 0.92, rng.randf_range(0.04, 0.36))
	return [cov, tone, ordr]


static func _sdf_at(sdf: PackedFloat32Array, bw: int, bh: int, x: int, y: int) -> float:
	if x < 0 or y < 0 or x >= bw or y >= bh:
		return 99.0
	return sdf[y * bw + x]


## Diamond grit chip (needle ends) stamped over its own bounding box.
static func _stamp_chip(cov: PackedFloat32Array, tone: PackedFloat32Array, ordr: PackedFloat32Array, cx: float, cy: float, ang: float, hl: float, hw: float, t: float, o: float) -> void:
	var ca := cos(ang)
	var sa := sin(ang)
	var ext := int(hl) + 2
	for y in range(maxi(1, int(cy) - ext), mini(PUFF_H - 1, int(cy) + ext + 1)):
		for x in range(maxi(1, int(cx) - ext), mini(PUFF_W - 1, int(cx) + ext + 1)):
			var lx := x + 0.5 - cx
			var ly := y + 0.5 - cy
			var u := (lx * ca + ly * sa) / hl
			if absf(u) >= 1.0:
				continue
			var w := hw * (1.0 - absf(u))
			var c := 1.0 - smoothstep(w - 0.5, w + 0.5, absf(-lx * sa + ly * ca))
			var i := y * PUFF_W + x
			if c > cov[i]:
				cov[i] = c
				tone[i] = t
				ordr[i] = o


static func _to_texture(ch: Array[PackedFloat32Array], w: int, h: int) -> Texture2D:
	var cov := ch[0]
	var tone := ch[1]
	var ordr := ch[2]
	var bytes := PackedByteArray()
	bytes.resize(w * h * 4)
	for y in h:
		for x in w:
			var i := y * w + x
			var edge := x == 0 or y == 0 or x == w - 1 or y == h - 1
			bytes[i * 4] = int(clampf(tone[i], 0.0, 1.0) * 255.0)
			bytes[i * 4 + 1] = int(clampf(ordr[i], 0.0, 1.0) * 255.0)
			bytes[i * 4 + 2] = 255
			bytes[i * 4 + 3] = 0 if edge else int(clampf(cov[i], 0.0, 1.0) * 255.0)
	var img := Image.create_from_data(w, h, false, Image.FORMAT_RGBA8, bytes)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)
