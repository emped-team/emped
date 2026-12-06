shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never;

// ZZZ / Guilty Gear Strive Directional Anime Cross-Flare, Starburst & Textured Skill Card Shader
// Supports directional momentum stretch along strike vector (directional_stretch / forward_bias),
// 1-2 frame peak luminosity flash (impact_flash), hard cel bands + graphic dark ink border.
uniform vec4 primary_color : source_color = vec4(0.96, 0.74, 0.26, 1.0);
uniform vec4 secondary_color : source_color = vec4(0.88, 0.40, 0.16, 1.0);
uniform vec4 ink_color : source_color = vec4(0.05, 0.03, 0.08, 1.0);
uniform float intensity : hint_range(0.5, 6.0) = 1.28;
uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform float spin_angle : hint_range(-6.283185, 6.283185) = 0.0;
uniform float use_secondary : hint_range(0.0, 1.0) = 0.0;
uniform float style_mode : hint_range(0.0, 5.0) = 0.0;
uniform float use_vfx_tex : hint_range(0.0, 1.0) = 0.0;
uniform sampler2D vfx_tex : source_color, filter_linear_mipmap, repeat_disable;
uniform float billboard_mode : hint_range(0.0, 1.0) = 1.0;
uniform float tex_only : hint_range(0.0, 1.0) = 0.0;
uniform float spin_speed : hint_range(-24.0, 24.0) = 0.0;
uniform float alpha_boost : hint_range(0.2, 2.4) = 1.0;
uniform float dark_core : hint_range(0.0, 1.0) = 0.0;
uniform float uv_scale : hint_range(0.25, 3.0) = 1.0;
uniform float directional_stretch : hint_range(1.0, 3.2) = 1.0;
uniform float forward_bias : hint_range(0.0, 0.65) = 0.0;
uniform float impact_flash : hint_range(0.0, 1.0) = 0.0;

float hash11(float p) {
	p = fract(p * 0.1031);
	p *= p + 33.33;
	p *= p + p;
	return fract(p);
}

void vertex() {
	if (billboard_mode > 0.5) {
		float c = cos(spin_angle);
		float s = sin(spin_angle);
		vec3 v = VERTEX;
		// Apply directional elongation in local quad space BEFORE rotating to screen-space strike_dir
		v.x *= directional_stretch;
		v.x += forward_bias * 0.22 * directional_stretch;
		VERTEX = vec3(v.x * c - v.y * s, v.x * s + v.y * c, v.z);

		float sx = length(MODEL_MATRIX[0].xyz);
		float sy = length(MODEL_MATRIX[1].xyz);
		float sz = length(MODEL_MATRIX[2].xyz);
		mat4 bb = mat4(
			INV_VIEW_MATRIX[0] * sx,
			INV_VIEW_MATRIX[1] * sy,
			INV_VIEW_MATRIX[2] * sz,
			MODEL_MATRIX[3]
		);
		MODELVIEW_MATRIX = VIEW_MATRIX * bb;
	}
}

void fragment() {
	vec2 p = (UV - vec2(0.5)) * 2.0;
	float r = length(p);
	float ang = atan(p.y, p.x);

	float uv_rot = TIME * spin_speed + (billboard_mode <= 0.5 ? spin_angle : 0.0);
	float rc = cos(uv_rot);
	float rs = sin(uv_rot);
	vec2 p_rot = vec2(p.x * rc - p.y * rs, p.x * rs + p.y * rc) / max(uv_scale, 0.25);
	vec2 rot_uv = p_rot * 0.5 + vec2(0.5);

	float safe_i = clamp(intensity, 0.55, 1.38);
	vec3 sec_wing = mix(primary_color.rgb, secondary_color.rgb, use_secondary);

	if (tex_only > 0.5 && use_vfx_tex > 0.5) {
		float in_bounds = step(0.0, rot_uv.x) * step(rot_uv.x, 1.0) * step(0.0, rot_uv.y) * step(rot_uv.y, 1.0);
		float corner_a = texture(vfx_tex, vec2(0.01, 0.01)).a;
		vec4 tex_s = texture(vfx_tex, clamp(rot_uv, vec2(0.0), vec2(1.0)));
		float shade = clamp(dot(tex_s.rgb, vec3(0.32, 0.54, 0.14)), 0.0, 1.0);
		float raw_m = (corner_a < 0.15) ? (tex_s.a * in_bounds) : (shade * in_bounds);
		float tex_mask = clamp(raw_m * alpha_boost, 0.0, 1.0);

		vec3 col;
		float hard_cut = smoothstep(0.20, 0.30, tex_mask);
		if (dark_core > 0.5) {
			float core_obsidian = smoothstep(0.44, 0.60, tex_mask * (0.42 + 0.58 * shade));
			float rim_flame = smoothstep(0.18, 0.34, tex_mask);
			vec3 rim_col = mix(sec_wing, primary_color.rgb * (safe_i * 1.04), rim_flame);
			col = mix(rim_col, ink_color.rgb, core_obsidian * 0.96);
		} else {
			float cel_hi = smoothstep(0.58, 0.66, tex_mask * shade);
			float cel_ink = hard_cut * (1.0 - smoothstep(0.34, 0.44, tex_mask));
			vec3 mid_c = mix(sec_wing, primary_color.rgb, smoothstep(0.34, 0.50, shade)) * safe_i;
			vec3 hot_c = mix(primary_color.rgb, vec3(0.99, 0.98, 0.92), 0.66) * safe_i;
			col = mix(mid_c, hot_c, cel_hi);
			col = mix(col, ink_color.rgb, cel_ink * 0.88);
		}

		float life_fade = 1.0 - smoothstep(0.56, 1.0, progress);
		float edge_fade = 1.0 - smoothstep(0.86, 0.99, r);
		ALBEDO = col;
		ALPHA = clamp(hard_cut * life_fade * edge_fade * 0.95, 0.0, 0.95);
	} else {
		// Snappy 1-2 frame anime impact pop & razor sharpening
		float pop = mix(0.84, 1.06, smoothstep(0.0, 0.10, progress)) * (1.0 - smoothstep(0.56, 1.0, progress) * 0.22);
		vec2 q = p / max(pop, 0.05);

		// Asymmetric forward-biased strike ray (+X exits farther along strike_dir!)
		float x_pos_bias = 1.0 + forward_bias * 0.38;
		float x_neg_bias = max(0.55, 1.0 - forward_bias * 0.45);
		float qx_asym = (q.x >= 0.0) ? (q.x / x_pos_bias) : (q.x / x_neg_bias);
		float ax_asym = abs(qx_asym);
		float ax = abs(q.x);
		float ay = abs(q.y);

		// 1) Primary razor impact slash along strike_dir (X)
		float half_w_h = mix(0.160, 0.042, progress) * pow(max(1.0 - ax_asym * 0.96, 0.0), 1.12);
		float ray_h = (1.0 - smoothstep(half_w_h * 0.76, half_w_h + 0.014, ay)) * (1.0 - smoothstep(0.86, 0.98, ax_asym));

		// 2) Crisp perpendicular cross-flare along Y
		float cross_len_scale = mix(1.0, 0.78, clamp((directional_stretch - 1.0) * 0.55, 0.0, 1.0));
		float ay_c = ay / max(cross_len_scale, 0.45);
		float half_w_v = mix(0.128, 0.034, progress) * pow(max(1.0 - ay_c * 1.18, 0.0), 1.12);
		float ray_v = (1.0 - smoothstep(half_w_v * 0.76, half_w_v + 0.014, ax)) * (1.0 - smoothstep(0.62, 0.80, ay_c));

		// 3) Asymmetric tilted secondary manga strike (~34 deg)
		vec2 qd = vec2(q.x * 0.829 - q.y * 0.559, q.x * 0.559 + q.y * 0.829);
		float half_w_d = mix(0.088, 0.024, progress) * pow(max(1.0 - abs(qd.x) * 1.42, 0.0), 1.18);
		float ray_d = (1.0 - smoothstep(half_w_d * 0.74, half_w_d + 0.012, abs(qd.y))) * (1.0 - smoothstep(0.46, 0.66, abs(qd.x))) * 0.94;

		// 4) Jagged asymmetric comic impact needles (10 crisp angular sectors, forward-biased along +X)
		float norm_a = (ang + 3.14159265) * 0.15915494;
		float sec = floor(norm_a * 10.0);
		float sub = abs(fract(norm_a * 10.0) - 0.5) * 2.0;
		float h_len = hash11(sec * 19.7 + 3.3);
		float fwd_ext = 1.0 + max(cos(ang), 0.0) * forward_bias * 0.42;
		float ray_len = min(0.96, mix(0.44, 0.90, h_len) * fwd_ext) * (1.0 - progress * 0.10);
		float needle_w = mix(0.22, 0.055, progress) * (1.0 - smoothstep(0.08, ray_len, r));
		float spark_needles = (1.0 - smoothstep(needle_w * 0.72, needle_w + 0.022, sub))
			* smoothstep(0.02, 0.09, r)
			* (1.0 - smoothstep(ray_len * 0.84, ray_len, r))
			* (1.0 - smoothstep(0.48, 0.96, progress));

		// 5) Crisp 4-point manga diamond core
		float diamond_r = ax_asym + ay;
		float core_sz = mix(0.31, 0.09, smoothstep(0.0, 0.72, progress));
		float core_flash = (1.0 - smoothstep(core_sz * 0.74, core_sz + 0.018, diamond_r)) * (1.0 - smoothstep(0.52, 0.94, progress));

		float flare_mask = clamp(max(max(ray_h, ray_v), max(ray_d, max(spark_needles, core_flash))), 0.0, 1.0);

		if (style_mode > 0.5 && style_mode < 1.5) {
			float petals = (0.5 + 0.5 * cos(ang * 5.0 + progress * 3.5)) * (1.0 - smoothstep(0.24, 0.88, r));
			flare_mask = clamp(max(flare_mask * 0.90, smoothstep(0.44, 0.54, petals) * (1.0 - progress * 0.55)), 0.0, 1.0);
		} else if (style_mode >= 1.5 && style_mode < 2.5) {
			float bolts = pow(clamp(0.5 + 0.5 * sin(ang * 10.0 + r * 10.0), 0.0, 1.0), 3.0) * (1.0 - smoothstep(0.52, 0.94, r));
			flare_mask = clamp(max(flare_mask, smoothstep(0.36, 0.48, bolts)), 0.0, 1.0);
		} else if (style_mode >= 2.5 && style_mode < 3.5) {
			float swirl = smoothstep(0.60, 0.70, sin(ang * 2.0 + r * 6.0 - progress * 5.0) * 0.5 + 0.5) * (1.0 - smoothstep(0.28, 0.90, r));
			flare_mask = clamp(max(flare_mask * 0.85, swirl), 0.0, 1.0);
		} else if (style_mode >= 3.5 && style_mode < 4.5) {
			float hex_star = pow(clamp(0.5 + 0.5 * cos(ang * 6.0), 0.0, 1.0), 2.8) * (1.0 - smoothstep(0.38, 0.92, r));
			flare_mask = clamp(max(flare_mask * 0.85, smoothstep(0.36, 0.48, hex_star)), 0.0, 1.0);
		} else if (style_mode >= 4.5) {
			float x_arms = (1.0 - smoothstep(0.08, 0.13, abs(ax - ay))) * (1.0 - smoothstep(0.56, 0.92, r));
			flare_mask = clamp(max(flare_mask * 0.70, x_arms), 0.0, 1.0);
		}

		// Hard cel silhouette + crisp dark ink border + 1-2F white exposure flash -> vibrant color fill
		float outer_cut = smoothstep(0.16, 0.22, flare_mask);
		float fill_cut = smoothstep(0.38, 0.45, flare_mask);
		float core_cut = smoothstep(0.70, 0.78, max(core_flash, flare_mask * (1.0 - smoothstep(0.18, 0.54, r))));

		// 1-2 frame high-luminosity pure-white hit flash at progress < 0.22
		float peak_flash = impact_flash * (1.0 - smoothstep(0.08, 0.26, progress));

		vec3 vivid_col = mix(sec_wing, primary_color.rgb, smoothstep(0.24, 0.62, 1.0 - r)) * min(safe_i, 1.24);
		vec3 paper_core = mix(primary_color.rgb, vec3(1.0, 0.99, 0.95), 0.88) * min(safe_i * 1.06, 1.32);

		vec3 col = mix(ink_color.rgb, vivid_col, fill_cut);
		col = mix(col, paper_core, clamp(core_cut + peak_flash * 0.65 * fill_cut, 0.0, 1.0));

		float life_fade = 1.0 - smoothstep(0.64, 1.0, progress);
		float bound = 1.0 - smoothstep(0.92, 0.995, r);
		ALBEDO = col;
		ALPHA = clamp(outer_cut * life_fade * bound * 0.96, 0.0, 0.96);
	}
}
