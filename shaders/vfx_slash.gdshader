shader_type spatial;
render_mode blend_mix, cull_disabled, unshaded, depth_draw_never;

// ZZZ / Guilty Gear Strive Style Cel-Shaded Anime Ribbon & Slash Arc Shader
// Hard-stepped 3-band anime ribbon: white-hot leading core -> vibrant archetype primary -> deep ink edge.
// Zero muddy blurred alpha blobs; crisp dry-brush notched tail breakup.
uniform vec4 core_color : source_color = vec4(1.0, 0.98, 0.94, 1.0);
uniform vec4 edge_color : source_color = vec4(0.32, 0.78, 0.96, 1.0);
uniform vec4 secondary_color : source_color = vec4(0.88, 0.48, 0.20, 1.0);
uniform vec4 ink_color : source_color = vec4(0.05, 0.03, 0.08, 1.0);
uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform float intensity : hint_range(0.5, 4.0) = 1.32;
uniform float scroll_speed : hint_range(0.0, 16.0) = 7.5;
uniform float trail_mode : hint_range(0.0, 1.0) = 0.0;
uniform float use_secondary : hint_range(0.0, 1.0) = 0.0;
uniform float pattern_mode : hint_range(0.0, 5.0) = 0.0;
uniform float use_vfx_tex : hint_range(0.0, 1.0) = 0.0;
uniform sampler2D vfx_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform float cel_sharpness : hint_range(0.5, 2.0) = 1.0;
uniform float head_flash : hint_range(0.0, 1.0) = 0.42;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void fragment() {
	vec2 uv = UV;

	// High-speed longitudinal anime brush streaks (stretched strongly along UV.x, crisp along UV.y)
	float flow = uv.x * 3.6 - TIME * scroll_speed * 0.42;
	float b1 = vnoise(vec2(flow, uv.y * 16.0));
	float b2 = vnoise(vec2(uv.x * 7.2 - TIME * scroll_speed * 0.72, uv.y * 38.0 + 3.1));
	float speed_grain = b1 * 0.62 + b2 * 0.38;
	float u_y = uv.y;
	float pat_accent = 0.0;
	float dark_vein = 0.0;

	if (pattern_mode > 0.5 && pattern_mode < 1.5) {
		// 1: FLAME cel tongues licking outward + sharp ember notches
		float tongue = sin(uv.x * 24.0 - TIME * 12.0 + b1 * 4.5) * 0.075 * (1.0 - uv.y * 0.35);
		u_y = clamp(uv.y + tongue, 0.0, 1.0);
		float ember = smoothstep(0.72, 0.80, vnoise(vec2(uv.x * 20.0 - TIME * 8.0, uv.y * 12.0)));
		pat_accent = clamp((1.0 - smoothstep(0.32, 0.78, uv.y)) * 0.68 + ember * 0.80, 0.0, 1.0);
	} else if (pattern_mode >= 1.5 && pattern_mode < 2.5) {
		// 2: LIGHTNING / HAKI razor crackle zigzags + graphic dark ink veins
		float zig = abs(fract(uv.x * 9.0 + b2 * 0.65) - 0.5) * 2.0;
		float crack = 1.0 - smoothstep(0.04, 0.13, abs(uv.y - (0.38 + zig * 0.44)));
		pat_accent = crack * 1.05;
		dark_vein = smoothstep(0.64, 0.76, vnoise(vec2(uv.x * 15.0 - TIME * 10.0, uv.y * 9.0))) * 0.82;
	} else if (pattern_mode >= 2.5 && pattern_mode < 3.5) {
		// 3: WIND BLADE razor supersonic air-shear ribbons
		float s_rib = sin(uv.y * 34.0 + uv.x * 8.0 - TIME * 15.0) * 0.5 + 0.5;
		speed_grain = mix(speed_grain, smoothstep(0.34, 0.68, s_rib), 0.55);
		pat_accent = smoothstep(0.68, 0.82, s_rib) * (1.0 - uv.y * 0.20);
	} else if (pattern_mode >= 3.5 && pattern_mode < 4.5) {
		// 4: ICE PRISM stepped crystalline fracture facets
		float fac = abs(fract(uv.x * 11.0 - uv.y * 2.8) - 0.5) * 2.0;
		float fac_b = abs(fract(uv.x * 6.5 + uv.y * 3.6) - 0.5) * 2.0;
		float cryst = smoothstep(0.62, 0.78, max(fac, fac_b));
		pat_accent = cryst;
		speed_grain = mix(speed_grain, cryst, 0.45);
	} else if (pattern_mode >= 4.5) {
		// 5: SHADOW CYBER stepped graphic chevron + dark ink core
		float step_x = floor(uv.x * 16.0) / 16.0;
		float chevr = abs(fract(step_x * 5.5 + uv.y * 2.2) - 0.5) * 2.0;
		pat_accent = smoothstep(0.66, 0.78, chevr);
		dark_vein = smoothstep(0.18, 0.52, 1.0 - uv.y) * 0.84;
	}

	if (use_vfx_tex > 0.5) {
		vec2 tex_uv = vec2(mix(abs(uv.x - 0.5) * 1.85, (1.0 - uv.x) * 0.92, trail_mode), mix(0.84, 0.16, u_y));
		vec4 tex_s = texture(vfx_tex, clamp(tex_uv, vec2(0.0), vec2(1.0)));
		speed_grain = mix(speed_grain, tex_s.a, mix(0.42, 0.18, trail_mode));
	}

	float edge_w = 0.028 / max(cel_sharpness, 0.5);

	// Longitudinal crescent envelope:
	// - Arc mode (0): sharp tapered crescent horns at both ends
	// - Live bone-ribbon mode (1): bold crescent head with razor-tapered leading tip & clean streaming tail
	float arc_u = pow(clamp(sin(uv.x * 3.14159265), 0.0, 1.0), 0.58);
	float live_head = 1.0 - smoothstep(0.955, 0.998, uv.x);
	float live_tail = smoothstep(0.0, 0.16, uv.x);
	float live_u = live_tail * live_head;
	float u_mask = mix(arc_u, live_u, trail_mode);

	// Dry-brush cel breakup strictly toward the trailing tail & fade-out progress (NEVER eats the active head!)
	float tail_frac = mix(clamp(1.0 - sin(uv.x * 3.14159265), 0.0, 1.0), clamp(1.0 - uv.x, 0.0, 1.0), trail_mode);
	float tail_erode = pow(tail_frac, 1.35) * mix(0.68, 0.46, trail_mode) + progress * 0.92;
	float notch_signal = speed_grain * 0.65 + u_y * 0.48 + (1.0 - tail_frac) * 0.36;
	float bristle_cut = smoothstep(tail_erode - edge_w, tail_erode + edge_w, notch_signal);

	// Cross-blade graphic silhouette (UV.y = 0 inner wake -> UV.y = 1 outer cutting edge)
	// Sleek forward-swept crescent tip at leading edge (UV.x -> 1.0) so head NEVER looks blunt!
	float head_tip_sweep = pow(smoothstep(0.84, 1.0, uv.x), 1.55) * trail_mode;
	float outer_edge_pos = 0.965 - (1.0 - u_mask) * 0.04;
	float outer_clip = 1.0 - smoothstep(outer_edge_pos - edge_w, outer_edge_pos + edge_w, u_y);
	float inner_cut = mix(0.08, 0.05, trail_mode)
		+ pow(tail_frac, 1.15) * mix(0.32, 0.28, trail_mode)
		+ head_tip_sweep * 0.88
		+ (speed_grain - 0.5) * 0.07 * (1.0 - head_tip_sweep);
	float inner_clip = smoothstep(inner_cut - edge_w, inner_cut + edge_w, u_y);

	float shape_mask = outer_clip * inner_clip * smoothstep(0.02, 0.14, u_mask) * bristle_cut;

	// ZZZ / Guilty Gear Strive Hard-Stepped 3-Band Cel Gradient + Crisp Graphic Ink Outline
	// Band 1: Outer razor ink outline (UV.y ~ 0.88..0.965) + subtle inner trailing ink accent
	float outer_ink = smoothstep(0.875 - edge_w, 0.875 + edge_w, u_y) * outer_clip;
	float inner_ink = smoothstep(inner_cut - edge_w, inner_cut + edge_w, u_y)
		* (1.0 - smoothstep(inner_cut + 0.055 - edge_w, inner_cut + 0.055 + edge_w, u_y)) * 0.78 * (1.0 - tail_frac * 0.45);
	float ink_mask = clamp(max(outer_ink, max(inner_ink, dark_vein * 0.82)), 0.0, 1.0);

	// Band 2: White-hot leading cutting core (UV.y ~ 0.62..0.875, punches brighter near leading head)
	float head_boost = smoothstep(0.45, 0.96, uv.x) * trail_mode * head_flash;
	float band_coord = u_y + (speed_grain - 0.5) * 0.08 + pat_accent * 0.18 + head_boost * 0.16;
	float primary_step = smoothstep(0.28 - edge_w, 0.28 + edge_w, band_coord);
	float core_step = smoothstep(0.64 - edge_w, 0.64 + edge_w, band_coord) * (1.0 - outer_ink);

	float safe_i = clamp(intensity, 0.55, 1.42);
	vec3 sec_rgb = mix(edge_color.rgb * 0.58, secondary_color.rgb, max(use_secondary, 0.22));
	vec3 pri_rgb = edge_color.rgb * min(safe_i, 1.32);
	vec3 hot_rgb = mix(edge_color.rgb, core_color.rgb, mix(0.84, 0.74, use_secondary)) * min(safe_i * 1.08, 1.44);

	vec3 col = mix(sec_rgb, pri_rgb, primary_step);
	col = mix(col, hot_rgb, clamp(max(core_step, pat_accent * 0.55) * (1.0 - tail_frac * 0.24), 0.0, 1.0));
	// Leading edge white-hot anime sakuga flash at the weapon/limb tip
	col = mix(col, vec3(1.0, 0.99, 0.96) * 1.25, clamp(head_boost * 0.58 * core_step, 0.0, 0.65));
	// Crisp graphic dark ink border on outer cutting edge & inner wake
	col = mix(col, ink_color.rgb, ink_mask * 0.94);

	float life_fade = 1.0 - smoothstep(0.58, 1.0, progress);
	float hard_alpha = smoothstep(0.24, 0.36, shape_mask * life_fade);
	ALBEDO = col;
	ALPHA = clamp(hard_alpha * 0.95 * life_fade, 0.0, 0.95);
}
