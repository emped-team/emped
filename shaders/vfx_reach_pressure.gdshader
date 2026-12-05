shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never;

// Auto reach VFX (hit_state_vfx_controller.play_reach_vfx) in the jungwon_vfx restraint rules: hollow centres,
// alpha <= 0.55, 2-tone cel fill + a dark keyline for value contrast (no whiteout), and hard-edged erosion (pieces
// break off, thinnest first) instead of a plastic alpha fade.
//   mode 0 = pressure ring, drawn ANALYTICALLY here (polar distance + fwidth AA, no texture): two dominant broken
//            arcs with needle-tapered ends (gaps >= 30 deg, so it never closes into a hit-state ring) + hairline
//            arcs. Widths are floored in screen pixels, so a ring 20-40 px wide at the game camera keeps a crisp
//            2-3 px arc and a 1-2 px keyline instead of a mip-blurred smudge. Layout comes from `seed`.
//            Per-move look (set per ring by hit_state_vfx_controller._reach_ring from the move's data):
//              gap_at / gap_open  the widest gap faces where the pressure goes (up = launch / OTG scoop, down =
//                                 chop / slam / dive, forward = shove, a pinwheel over a spin's hits) and opens wider
//              tip_sharp          arc-end taper: bare fist needle ends (> 1) vs gloves blunt round ends (< 1)
//              hair_len           hairline span: bare long sharp barbs vs gloves short stubs
//              hair_style         the move's element: 1 lightning zigzag hairlines, 2 flame-curl hairlines, 3 magma
//                                 (bare only: the main arcs break into embers once they start eroding)
//   mode 1 = grit puff, a forged mask (scripts/vfx_readability/vfx_mask_forge.gd). Channels are DATA:
//            A coverage, R tone, G erosion order, B alpha weight (hollow body ~0.4, lit ridge 1.0).
//   mode 2 = grit needle (tapered both ends, widest at 35%), oriented along its flight on the CPU; light core with
//            a dark rim so it reads on both the floor and the pale wall.

uniform int mode = 0;
uniform sampler2D mask_tex : filter_linear_mipmap, repeat_disable;
uniform vec4 primary_color : source_color = vec4(0.55, 0.84, 0.90, 1.0);
uniform vec4 core_color : source_color = vec4(0.94, 0.97, 0.95, 1.0);
uniform vec4 rim_color : source_color = vec4(0.03, 0.20, 0.30, 1.0);
uniform float alpha_max : hint_range(0.0, 1.0) = 0.50;
uniform float hair_alpha : hint_range(0.0, 1.0) = 0.30;
uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform float erode_from : hint_range(0.0, 1.0) = 0.30;
uniform float billboard_mode : hint_range(0.0, 1.0) = 0.0;  // 1 = Y-locked camera-facing quad (puffs)
uniform float flip_x : hint_range(0.0, 1.0) = 0.0;
// ring (mode 0), all in quad units: the quad spans -1..1, the main arc sits at ring_frac
uniform float ring_frac = 0.74;
uniform float arc_w = 0.10;     // dominant arc full width at its thickest
uniform float key_w = 0.045;    // keyline width (outer side; inner side is 60%)
uniform float seed = 0.0;
uniform float roll = 0.0;
// per-move look (hit_state_vfx_controller._reach_ring): all default to the plain ring
uniform float gap_at = -1.0;    // turns: centre of the widest gap = the way the pressure opens (up = launch,
                                // down = slam); < 0 = free, `roll` places the layout
uniform float gap_open = 0.0;   // extra turns added to that gap (a C-shape instead of a broken O)
uniform float tip_sharp = 1.0;  // arc-end taper: > 1 needle ends (bare fist), < 1 blunt rounded ends (gloves)
uniform float hair_len = 1.0;   // hairline span scale (bare: long sharp barbs, gloves: short stubs)
uniform int hair_style = 0;     // 0 smooth, 1 zigzag (lightning), 2 curling out (flame), 3 ember-broken (magma)


void vertex() {
	if (billboard_mode > 0.5) {
		vec3 cr = INV_VIEW_MATRIX[0].xyz;
		vec3 right = normalize(vec3(cr.x, 0.0, cr.z) + vec3(0.00001, 0.0, 0.0));
		vec3 up = vec3(0.0, 1.0, 0.0);
		float sx = length(MODEL_MATRIX[0].xyz);
		float sy = length(MODEL_MATRIX[1].xyz);
		mat4 bb = mat4(vec4(right * sx, 0.0), vec4(up * sy, 0.0), vec4(cross(right, up), 0.0), MODEL_MATRIX[3]);
		MODELVIEW_MATRIX = VIEW_MATRIX * bb;
	}
}

float hash11(float v) {
	return fract(sin(v * 12.9898 + 78.233) * 43758.5453);
}

// needle taper along an arc: 0 at both ends, 1 at `peak`; sharp > 1 = longer needle ends
float taper(float s, float peak, float sharp) {
	float u = s < peak ? 0.5 * s / peak : 0.5 + 0.5 * (s - peak) / (1.0 - peak);
	return pow(sin(3.14159265 * clamp(u, 0.0, 1.0)), sharp);
}

// one arc: returns (stroke cov, stroke+keyline cov, tone 0..1, erosion order) at polar (r, a), a in 0..1 turns
vec4 arc(float r, float a, float px, float rad, float a0, float span, float peak, float sharp, float wmax,
		float kw, float core_k, float o_base, float o_rng, float chunks, float cseed) {
	float s = fract(a - a0 + 1.0) / span;
	if (s >= 1.0) {
		return vec4(0.0, 0.0, 0.5, 0.0);
	}
	float w = taper(s, peak, sharp);
	float hw = 0.5 * wmax * w;
	float dist = abs(r - rad);
	float c_stroke = clamp((hw - dist) / px + 0.5, 0.0, 1.0) * step(0.18 * px, hw);
	float k_side = (r > rad) ? kw : 0.6 * kw;
	float k_eff = k_side * smoothstep(0.05, 0.35, w);
	float c_all = clamp((hw + k_eff - dist) / px + 0.5, 0.0, 1.0) * step(0.18 * px, hw);
	float core = (1.0 - smoothstep(0.15, 0.55, dist / max(hw, 1e-5))) * smoothstep(0.50, 0.85, w) * core_k;
	float ch = floor(s * chunks);
	float o = o_base + o_rng * (0.50 * hash11(ch + cseed) + 0.38 * w + 0.12 * fract(s * chunks))
		- 0.25 * pow(dist / (hw + k_eff + 1e-5), 2.0);
	return vec4(c_stroke, c_all, 0.5 + 0.5 * core, clamp(o, 0.0, 1.0));
}

void fragment() {
	vec3 col = primary_color.rgb;
	float alpha = 0.0;
	// no fade-in: a fresh mark is at full strength on its first frame (the arrival ring IS the hit frame)
	float e = smoothstep(erode_from, 0.92, progress) * 1.10;

	if (mode == 0) {
		vec2 p = (UV - vec2(0.5)) * 2.0;
		float r = length(p);
		float px = max(fwidth(r), 1e-5);
		// layout from the seed: arc A ~190-215 deg, two gaps of 32-54 deg, arc B the rest; gap_open widens gap 1
		// (taken from arc A) and gap_at turns the layout so that gap faces the opening direction
		float g1 = mix(0.09, 0.15, hash11(seed * 1.7 + 0.3)) + gap_open;
		float g2 = mix(0.09, 0.13, hash11(seed * 3.1 + 1.1));
		float spa = mix(0.53, 0.60, hash11(seed * 5.3 + 2.7)) - 0.8 * gap_open;
		float spb = 1.0 - spa - g1 - g2;
		float rl = gap_at >= 0.0 ? (gap_at - spa - 0.5 * g1) * TAU : roll;
		float a = fract(atan(p.y, p.x) / TAU - rl / TAU + 1.0);
		// widths never drop under a few screen pixels: presence survives the far game camera
		float wmain = max(arc_w, 3.2 * px);
		float kw = max(key_w, 1.8 * px);
		float whair = max(0.30 * arc_w, 1.0 * px);
		float rb = ring_frac * (1.0 + 0.02 * (hash11(seed * 7.9) - 0.5));
		vec4 A = arc(r, a, px, ring_frac, 0.0, spa, mix(0.28, 0.42, hash11(seed + 4.0)), 0.75 * tip_sharp, wmain, kw, 1.0, 0.34, 0.60, 3.0, seed * 13.0);
		vec4 B = arc(r, a, px, rb, spa + g1, spb, mix(0.55, 0.70, hash11(seed + 5.0)), 0.85 * tip_sharp, wmain * 0.72, kw, 0.7, 0.28, 0.52, 2.0, seed * 17.0 + 3.0);
		vec4 M = A.y >= B.y ? A : B;
		// hairlines: two outer ones shearing off the thick side, one inner (stays outside 0.82 of the radius)
		float hmax = 0.0;
		float hord = 0.0;
		for (int i = 0; i < 3; i++) {
			float fi = float(i);
			float hr = ring_frac * (i < 2 ? mix(1.12, 1.24, hash11(seed * 2.3 + fi)) : mix(0.84, 0.88, hash11(seed * 2.9)));
			float h0 = i < 2 ? mix(-0.02, 0.40, hash11(seed * 4.1 + fi * 1.3)) * spa : spa + g1 + mix(0.0, 0.5, hash11(seed * 6.1)) * spb;
			float hs = mix(0.08, 0.19, hash11(seed * 8.3 + fi * 2.1)) * hair_len;
			float ss = fract(a - h0 + 1.0) / hs;
			if (ss < 1.0) {
				float hr_s = hr;
				if (hair_style == 1) {
					hr_s += ring_frac * 0.045 * (abs(fract(ss * 2.5) * 2.0 - 1.0) * 2.0 - 1.0);  // zigzag
				} else if (hair_style == 2) {
					hr_s += ring_frac * (i < 2 ? 0.14 : -0.06) * ss * ss;  // curls away like a flame tongue
				}
				float hw = 0.5 * whair * taper(ss, mix(0.3, 0.7, hash11(seed + fi * 9.0)), 1.2 * tip_sharp);
				float c = clamp((hw - abs(r - hr_s)) / px + 0.5, 0.0, 1.0) * step(0.15 * px, hw);
				if (c > hmax) {
					hmax = c;
					hord = 0.04 + 0.28 * hash11(floor(ss * 2.0) + seed * 3.0 + fi);
				}
			}
		}
		float keep_m = smoothstep(e - 0.03, e + 0.03, M.w + 0.02);
		if (hair_style == 3 && tip_sharp >= 0.8) {
			// magma (bare): once the erosion starts the main arcs come apart into short thick embers; a fresh ring
			// stays whole (cut from frame 0 every magma ring read as the same segmented sausage), gloves never cut
			keep_m *= mix(1.0, step(0.17, fract(a * 7.0 + hash11(seed * 2.2))), smoothstep(0.35, 0.60, e));
		}
		float keep_h = smoothstep(e - 0.03, e + 0.03, hord + 0.02);
		vec3 body = mix(primary_color.rgb, core_color.rgb, smoothstep(0.66, 0.96, M.z) * 0.80);
		float in_stroke = M.y > 0.0 ? M.x / M.y : 0.0;
		vec3 c_main = mix(rim_color.rgb, body, in_stroke);
		float a_main = M.y * keep_m * mix(min(alpha_max * 1.10, 0.55), alpha_max, in_stroke);
		float a_hair = hmax * keep_h * hair_alpha;
		col = a_main >= a_hair ? c_main : mix(primary_color.rgb, core_color.rgb, 0.35);
		alpha = max(a_main, a_hair);
	} else if (mode == 1) {
		vec2 uv = UV;
		if (flip_x > 0.5) {
			uv.x = 1.0 - uv.x;
		}
		vec4 m = texture(mask_tex, uv);
		float keep = smoothstep(e - 0.035, e + 0.035, m.g + 0.02);
		col = mix(rim_color.rgb, primary_color.rgb, smoothstep(0.14, 0.44, m.r));
		col = mix(col, core_color.rgb, smoothstep(0.66, 0.96, m.r) * 0.80);
		alpha = m.a * keep * alpha_max * m.b;
	} else {
		// needle: x along the flight (0 tail .. 1 head), widest at 35% from the head; erodes from the tail
		float x = 1.0 - UV.x;
		float y = abs(UV.y - 0.5) * 2.0;
		float w = taper(x, 0.35, 0.9);
		float py = max(fwidth(y), 1e-5);
		float c = clamp((w - y) / py + 0.5, 0.0, 1.0) * step(e * 0.9, 1.0 - x);
		// light core + dark rim; the rim never drops under ~1 screen pixel, so the needle keeps its edge when tiny
		col = mix(rim_color.rgb, primary_color.rgb, smoothstep(0.0, max(0.45 * w, 1.3 * py), w - y));
		alpha = c * alpha_max;
	}

	ALBEDO = col;
	ALPHA = clamp(alpha, 0.0, 0.55);
}
