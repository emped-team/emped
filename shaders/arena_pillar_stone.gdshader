shader_type spatial;
render_mode diffuse_toon, specular_toon;

// Ancient Ruined Travertine & Fluted Marble Pillar / Arch / Wall / Dais Shader v3
// style_mode = 0.0: Sky Colosseum sunlit travertine & golden runes
// style_mode = 1.0: Rooftop Cyberpunk wet-concrete & steel structural pylons / HVAC decks
// style_mode = 2.0: Cyberpunk Tokyo multi-tier night skyscraper skyline (single merged draw call!)

uniform float style_mode : hint_range(0.0, 2.0) = 0.0;
uniform vec4 marble_light : source_color = vec4(0.74, 0.68, 0.58, 1.0);
uniform vec4 marble_shadow : source_color = vec4(0.46, 0.41, 0.35, 1.0);
uniform vec4 crevice_moss : source_color = vec4(0.24, 0.39, 0.36, 1.0);
uniform vec4 gold_rune_color : source_color = vec4(0.88, 0.68, 0.24, 1.0);
uniform vec4 rim_color : source_color = vec4(0.95, 0.87, 0.68, 1.0);
uniform vec4 cyber_accent_a : source_color = vec4(0.18, 0.88, 1.0, 1.0);
uniform vec4 cyber_accent_b : source_color = vec4(0.98, 0.24, 0.62, 1.0);
uniform vec4 cyber_amber : source_color = vec4(1.0, 0.72, 0.20, 1.0);

uniform float fluting_strength : hint_range(0.0, 1.0) = 0.55;
uniform float fluting_count : hint_range(4.0, 24.0) = 14.0;
uniform float rune_band_strength : hint_range(0.0, 1.0) = 0.85;
uniform float moss_amount : hint_range(0.0, 1.0) = 0.36;
uniform float rim_strength : hint_range(0.0, 1.2) = 0.32;

// Optional texture hooks (bound automatically when assets/textures/arena/*.png exist)
uniform sampler2D pillar_albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform float use_pillar_albedo_tex : hint_range(0.0, 1.0) = 0.0;
uniform sampler2D stone_normal_tex : hint_normal, filter_linear_mipmap, repeat_enable;
uniform float use_stone_normal_tex : hint_range(0.0, 1.0) = 0.0;
uniform sampler2D stone_roughness_tex : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform float use_stone_roughness_tex : hint_range(0.0, 1.0) = 0.0;
uniform float tex_uv_scale : hint_range(0.05, 1.0) = 0.24;

varying vec3 v_world_pos;
varying vec3 v_world_normal;
varying vec3 v_local_pos;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.23);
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

float fbm2(vec2 p) {
	return vnoise(p) * 0.64 + vnoise(p * 2.15 + vec2(3.1, 5.7)) * 0.36;
}

void vertex() {
	v_local_pos = VERTEX;
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_world_normal = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	vec3 wp = v_world_pos;
	vec3 wn = normalize(v_world_normal);
	float top_light = smoothstep(0.6, 0.9, wn.y);
	float vertical_face = 1.0 - smoothstep(0.55, 0.85, abs(wn.y));

	if (style_mode < 0.5) {
		// === STYLE 0: SKY COLOSSEUM & CLOSED ARENA TRAVERTINE, ASHLAR MASONRY & FLUTED MARBLE ===
		float use_x = smoothstep(0.45, 0.75, abs(wn.x));
		float wall_h = mix(wp.x, wp.z, use_x);
		float is_fluted_col = step(0.40, fluting_strength) * vertical_face;

		float flute_wave = sin(UV.x * 6.2831853 * fluting_count);
		float flute_groove = smoothstep(-0.35, 0.65, flute_wave);
		float flute_ridge = smoothstep(0.45, 0.92, flute_wave);
		float flute_shade = mix(1.0, mix(0.74, 1.06, flute_groove), fluting_strength * vertical_face);

		float course_f = fract(wp.y * 0.92);
		float course_edge = min(course_f, 1.0 - course_f);
		float proc_course_seam = (1.0 - smoothstep(0.022, 0.068, course_edge)) * (1.0 - fluting_strength * 0.65) * vertical_face;
		float proc_course_chamfer = smoothstep(0.032, 0.075, course_edge) * (1.0 - smoothstep(0.085, 0.175, course_edge)) * (1.0 - fluting_strength * 0.65) * vertical_face;

		vec2 top_uv = wp.xz * 0.48;
		top_uv.x += mod(floor(top_uv.y), 2.0) * 0.5;
		vec2 top_f = fract(top_uv);
		float top_edge = min(min(top_f.x, 1.0 - top_f.x), min(top_f.y, 1.0 - top_f.y));
		float proc_top_seam = (1.0 - smoothstep(0.022, 0.068, top_edge)) * top_light;
		float proc_top_chamfer = smoothstep(0.032, 0.075, top_edge) * (1.0 - smoothstep(0.085, 0.175, top_edge)) * top_light;

		// Triplanar UVs for walls/daises/arches; cylindrical UV for fluted marble columns
		vec2 tri_uv = mix(vec2(wall_h, wp.y), wp.xz, top_light) * tex_uv_scale;
		vec2 puv = mix(tri_uv, vec2(UV.x * 2.0, UV.y), is_fluted_col);

		float tex_rough_s = (use_stone_roughness_tex > 0.5 && is_fluted_col < 0.5) ? texture(stone_roughness_tex, tri_uv).r : 0.68;
		float tex_mortar = (use_stone_roughness_tex > 0.5 && is_fluted_col < 0.5) ? smoothstep(0.80, 0.94, tex_rough_s) : 0.0;
		float tex_chamfer = (use_stone_roughness_tex > 0.5 && is_fluted_col < 0.5) ? smoothstep(0.65, 0.80, tex_rough_s) * (1.0 - tex_mortar) : 0.0;

		float has_ashlar_tex = step(0.5, use_stone_roughness_tex) * (1.0 - is_fluted_col);
		float course_seam = mix(proc_course_seam, tex_mortar * 0.88 * vertical_face, has_ashlar_tex);
		float top_seam = mix(proc_top_seam, tex_mortar * 0.88 * top_light, has_ashlar_tex);
		float bevel_chamfer = mix(max(proc_course_chamfer, proc_top_chamfer), tex_chamfer, has_ashlar_tex);

		vec2 streak_uv = vec2(wall_h * 1.45, wp.y * 0.28);
		float streaks = vnoise(streak_uv);
		float grain = fbm2(vec2(wall_h * 1.8, wp.y * 1.5 + wp.z * 0.4));

		vec3 col = mix(marble_shadow.rgb, marble_light.rgb, grain * 0.62 + 0.32);
		if (use_pillar_albedo_tex > 0.5) {
			vec3 ptex = texture(pillar_albedo_tex, puv).rgb;
			float ptex_luma = dot(ptex, vec3(0.299, 0.587, 0.114));
			vec3 mat_ref = mix(marble_shadow.rgb, marble_light.rgb, 0.56);
			vec3 graded_ptex = clamp(mix(ptex * 0.82, mat_ref * clamp(ptex_luma * 1.85, 0.52, 1.22), 0.62), vec3(0.08), vec3(0.46));
			col = mix(col, graded_ptex, mix(0.62, 0.50, is_fluted_col));
		}

		// Micro-bevel sunlit edge lift on stone block chamfers & marble flute crests
		col *= flute_shade;
		col *= (1.0 + bevel_chamfer * 0.06 + flute_ridge * fluting_strength * vertical_face * 0.04);
		col = mix(col, marble_shadow.rgb * 0.72, streaks * 0.30 * vertical_face);
		col = mix(col, marble_shadow.rgb * 0.54, max(course_seam * 0.66, top_seam * 0.64));

		// Subtle weathered hairline cracks across walls, arches & pillars (matte recessed crevices)
		vec2 crack_coord = mix(vec2(wall_h, wp.y), wp.xz, top_light);
		float cr_v = vnoise(crack_coord * 1.18 + vec2(11.3, -5.7));
		float pillar_crack = (1.0 - smoothstep(0.0, 0.025, abs(cr_v - 0.5))) * smoothstep(0.46, 0.78, vnoise(crack_coord * 0.52 + vec2(-2.9, 9.4)));
		col = mix(col, marble_shadow.rgb * 0.46, pillar_crack * 0.52);

		float base_moss = (1.0 - smoothstep(0.0, 1.85, max(0.0, wp.y))) * smoothstep(0.32, 0.76, vnoise(wp.xz * 1.2 + vec2(wp.y * 0.7)));
		float seam_moss = course_seam * smoothstep(0.42, 0.75, grain);
		float flute_crevice = (1.0 - flute_groove) * fluting_strength * vertical_face * 0.38;
		float moss_mask = clamp((base_moss * 0.75 + seam_moss * 0.55 + flute_crevice) * moss_amount, 0.0, 0.72);
		col = mix(col, crevice_moss.rgb, moss_mask);

		float band_a = 1.0 - smoothstep(0.05, 0.14, abs(fract(wp.y * 0.34 + 0.18) - 0.5));
		float band_edge = 1.0 - smoothstep(0.015, 0.045, abs(abs(fract(wp.y * 0.34 + 0.18) - 0.5) - 0.11));
		float meander = step(0.46, fract(wall_h * 1.65)) * step(0.32, fract(wp.y * 3.2));
		float rune_mask = clamp((band_edge * 0.95 + band_a * meander * 0.75) * rune_band_strength * vertical_face, 0.0, 1.0);

		col = mix(col, marble_light.rgb * 0.88, top_light * 0.16);
		col = mix(col, gold_rune_color.rgb, rune_mask);

		// Tactile roughness contrast: polished bevels & flute ridges (~0.50) vs matte cracks, seams & moss (~0.93)
		float stone_r = mix(0.60, 0.76, grain);
		if (has_ashlar_tex > 0.5) {
			stone_r = mix(stone_r, clamp(mix(0.54, 0.90, tex_rough_s), 0.50, 0.94), 0.72);
		}
		stone_r = mix(stone_r, mix(0.84, 0.50, flute_groove), fluting_strength * vertical_face * 0.72);
		stone_r = clamp(stone_r - bevel_chamfer * 0.10, 0.48, 0.94);
		float crevice = clamp(max(max(course_seam, top_seam), max(pillar_crack * 0.92, moss_mask * 0.90)), 0.0, 1.0);
		stone_r = mix(stone_r, 0.94, crevice);

		ALBEDO = col;
		ROUGHNESS = mix(stone_r, 0.26, rune_mask);
		METALLIC = mix(0.05, 0.62, rune_mask);
		if (use_stone_normal_tex > 0.5) {
			NORMAL_MAP = texture(stone_normal_tex, puv).rgb;
			NORMAL_MAP_DEPTH = 0.74 * (1.0 - moss_mask * 0.45) * (1.0 - rune_mask * 0.55);
		} else {
			NORMAL_MAP = vec3(0.5, 0.5, 1.0);
			NORMAL_MAP_DEPTH = 0.0;
		}
		EMISSION = gold_rune_color.rgb * rune_mask * 0.055;
	} else if (style_mode < 1.5) {
		// === STYLE 1: ROOFTOP CYBERPUNK WET CONCRETE & STEEL PYLONS / HVAC DECKS ===
		float use_x = smoothstep(0.45, 0.75, abs(wn.x));
		vec2 wall_uv = mix(wp.xy, wp.zy, use_x);
		vec2 cuv = mix(wall_uv, wp.xz, top_light) * tex_uv_scale;

		vec2 pgrid = fract(cuv * 4.0);
		float pedge = min(min(pgrid.x, 1.0 - pgrid.x), min(pgrid.y, 1.0 - pgrid.y));
		float panel_seam = 1.0 - smoothstep(0.018, 0.048, pedge);
		float panel_chamfer = smoothstep(0.025, 0.060, pedge) * (1.0 - smoothstep(0.070, 0.145, pedge));
		float panel_id = hash21(floor(cuv * 2.0));
		vec3 col = mix(marble_shadow.rgb, marble_light.rgb, panel_id * 0.55 + 0.25);
		if (use_pillar_albedo_tex > 0.5) {
			vec3 ctex = texture(pillar_albedo_tex, cuv).rgb;
			col = mix(col, clamp(ctex * 1.25, vec3(0.04), vec3(0.34)), 0.78);
		}
		col *= (1.0 + panel_chamfer * 0.07);

		// Subtle horizontal steel flange seams + weathered concrete cracks + lower yellow-black hazard skirt
		float flange = 1.0 - smoothstep(0.02, 0.055, abs(fract(wp.y * 0.85) - 0.5));
		float c_cr = vnoise(cuv * 4.5 + vec2(8.1, -3.4));
		float c_crack = (1.0 - smoothstep(0.0, 0.022, abs(c_cr - 0.5))) * smoothstep(0.50, 0.80, vnoise(cuv * 1.8));
		col = mix(col, marble_shadow.rgb * 0.52, clamp(max(flange * 0.65 * vertical_face, max(panel_seam * 0.45, c_crack * 0.45)), 0.0, 1.0));

		float base_hazard = smoothstep(0.02, 0.06, wp.y) * (1.0 - smoothstep(0.28, 0.34, wp.y)) * vertical_face;
		float h_chev = step(0.48, fract((wp.x + wp.z) * 1.15));
		vec3 h_col = mix(vec3(0.04, 0.045, 0.075), cyber_amber.rgb * 0.85, h_chev);
		col = mix(col, h_col, base_hazard * 0.88);

		// Subtle cyan/magenta LED accent slit near upper crown (controlled below bloom bleed)
		float neon_slit = (1.0 - smoothstep(0.015, 0.045, abs(fract(wp.y * 0.42 + 0.14) - 0.5))) * vertical_face * rune_band_strength;
		float alt_col = step(0.0, wp.x * wp.z);
		vec3 slit_col = mix(cyber_accent_a.rgb, cyber_accent_b.rgb, alt_col);
		col = mix(col, slit_col, neon_slit * 0.85);

		// Wet top sheen vs matte concrete crevices & brushed steel flanges
		float wet_top = top_light * smoothstep(0.42, 0.72, vnoise(wp.xz * 0.45));
		float conc_r = clamp(0.62 - panel_chamfer * 0.10, 0.46, 0.72);
		conc_r = mix(conc_r, 0.88, clamp(max(panel_seam, c_crack), 0.0, 1.0));
		conc_r = mix(conc_r, 0.36, flange * vertical_face);

		ALBEDO = col;
		ROUGHNESS = mix(conc_r, 0.15, max(wet_top, neon_slit));
		METALLIC = mix(0.24, 0.54, max(flange * vertical_face, wet_top));
		if (use_stone_normal_tex > 0.5) {
			NORMAL_MAP = texture(stone_normal_tex, cuv).rgb;
			NORMAL_MAP_DEPTH = mix(0.78, 0.24, wet_top);
		} else {
			NORMAL_MAP = vec3(0.5, 0.5, 1.0);
			NORMAL_MAP_DEPTH = 0.0;
		}
		EMISSION = slit_col * neon_slit * 0.66 + cyber_amber.rgb * base_hazard * h_chev * 0.05;
	} else {
		// === STYLE 2: CYBERPUNK TOKYO NIGHT SKYLINE FACADE (Single Merged Draw Call!) ===
		float use_x = smoothstep(0.45, 0.75, abs(wn.x));
		float horiz_coord = mix(wp.x, wp.z, use_x);
		float bldg_hash = hash21(vec2(floor((wp.x + 140.0) * 0.08), floor((wp.z + 140.0) * 0.08)));

		// Curtain-wall grid: skyscraper floor bands & vertical window mullions
		float floor_y = wp.y * 0.62;
		float floor_idx = floor(floor_y);
		float floor_f = fract(floor_y);
		float win_y = smoothstep(0.18, 0.28, floor_f) * (1.0 - smoothstep(0.74, 0.84, floor_f));

		float col_x = horiz_coord * 0.82;
		float col_idx = floor(col_x);
		float col_f = fract(col_x);
		float win_x = smoothstep(0.14, 0.24, col_f) * (1.0 - smoothstep(0.76, 0.86, col_f));

		float win_cell = win_x * win_y * vertical_face;
		float rnd_floor = hash21(vec2(floor_idx * 1.7 + bldg_hash * 13.0, bldg_hash * 7.3));
		float rnd_win = hash21(vec2(col_idx + bldg_hash * 19.0, floor_idx * 3.1));

		// Realistic dark corporate towers punctuated by horizontal glowing floor strips & penthouse bands
		float band_lit = step(0.56, rnd_floor) * step(0.32, rnd_win);
		float continuous_strip = step(0.86, fract(floor_idx * 0.125 + bldg_hash));
		float lit_mask = clamp(max(band_lit, continuous_strip * 0.92) * win_cell, 0.0, 1.0);

		// Palette per tower & floor: warm sodium amber, electric cyan, cyber magenta, crisp office blue-white
		float pal_pick = hash21(vec2(bldg_hash * 23.0, floor(floor_idx * 0.25)));
		vec3 win_col = cyber_amber.rgb;
		if (pal_pick > 0.72) {
			win_col = cyber_accent_a.rgb;
		} else if (pal_pick > 0.56) {
			win_col = cyber_accent_b.rgb;
		} else if (pal_pick > 0.36) {
			win_col = vec3(0.78, 0.88, 1.0);
		}

		// Architectural dark slate-indigo glass curtain wall + lower urban violet haze gradient
		float height_fade = smoothstep(-26.0, 18.0, wp.y);
		vec3 facade_col = mix(vec3(0.032, 0.032, 0.072), vec3(0.075, 0.068, 0.145), height_fade * 0.75 + bldg_hash * 0.25);
		facade_col = mix(facade_col, vec3(0.11, 0.07, 0.19), (1.0 - height_fade) * 0.55);

		// Top cornice neon glow band near top of rooftops
		float roof_glow = top_light * 0.14;
		float emit_amp = mix(0.35, 0.96, smoothstep(-22.0, 8.0, wp.y));

		ALBEDO = mix(facade_col, win_col, lit_mask * 0.88);
		ROUGHNESS = mix(0.38, 0.18, win_cell);
		METALLIC = 0.45;
		NORMAL_MAP = vec3(0.5, 0.5, 1.0);
		NORMAL_MAP_DEPTH = 0.0;
		EMISSION = win_col * lit_mask * emit_amp * 0.88 + cyber_accent_a.rgb * roof_glow * 0.22;
	}
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float shadow_cut = smoothstep(0.18, 0.52, ATTENUATION);
	float band_lit = smoothstep(-0.10, 0.04, ndl) * shadow_cut;
	float band_key = smoothstep(0.42, 0.56, ndl) * shadow_cut;

	float cel = mix(0.36, 0.82, band_lit);
	cel = mix(cel, 0.94, band_key);
	vec3 shadow_sky = (style_mode < 0.5) ? vec3(0.58, 0.68, 0.94) : vec3(0.42, 0.38, 0.78);
	vec3 lit_warm = (style_mode < 0.5) ? vec3(1.00, 0.96, 0.89) : vec3(1.00, 0.86, 0.76);
	DIFFUSE_LIGHT += (LIGHT_COLOR / PI) * cel * mix(shadow_sky, lit_warm, band_lit);

	// Directional rim kick + satin marble/bevel sheen (0 in matte cracks/moss) + crisp gold/wet specular
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.8);
	float rim_step = smoothstep(0.42, 0.64, fres);
	float dir_gate = smoothstep(-0.20, 0.30, ndl) * shadow_cut;
	vec3 half_vec = normalize(LIGHT + VIEW);
	float ndh = max(dot(NORMAL, half_vec), 0.0);

	float stone_satin = smoothstep(0.86, 0.48, ROUGHNESS) * (1.0 - smoothstep(0.28, 0.52, METALLIC));
	float stone_spec = smoothstep(0.60, 0.88, ndh) * band_lit * shadow_cut * stone_satin;
	vec3 stone_hi = (style_mode < 0.5) ? vec3(0.98, 0.94, 0.86) : vec3(0.62, 0.72, 0.86);

	float spec_gate = (style_mode < 1.5) ? smoothstep(0.25, 0.55, METALLIC) : 0.14;
	float gold_spec = smoothstep(0.84, 0.92, ndh) * band_lit * shadow_cut * spec_gate;
	vec3 spec_col = (style_mode < 0.5) ? gold_rune_color.rgb : cyber_accent_a.rgb;
	SPECULAR_LIGHT += rim_color.rgb * (LIGHT_COLOR / PI) * rim_step * dir_gate * (rim_strength * 0.42);
	SPECULAR_LIGHT += stone_hi * (LIGHT_COLOR / PI) * stone_spec * ((style_mode < 0.5) ? 0.085 : 0.075);
	SPECULAR_LIGHT += spec_col * (LIGHT_COLOR / PI) * gold_spec * 0.45;
}
