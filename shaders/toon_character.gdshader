shader_type spatial;
render_mode diffuse_toon, specular_toon;

// Anime Cel Shading v3 — Look-Dev Painterly Cel Edition
// 100% backward-compatible with all v1/v2 uniforms + WebGL2 (gl_compatibility) safe.
// Material separation: 0.0=Matte Cloth, 1.0=Skin (warm coral SSS, 0 specular),
// 2.0=Hair (curved anime Angel-Ring), 3.0=Metal/Armor (2-tier anime specular).

uniform vec4 albedo_color : source_color = vec4(0.2, 0.45, 0.96, 1.0);
uniform vec4 rim_color : source_color = vec4(0.85, 0.95, 1.0, 1.0);
uniform float rim_power : hint_range(1.0, 6.0) = 2.8;
uniform float rim_strength : hint_range(0.0, 1.5) = 0.24;
uniform float flash_amount : hint_range(0.0, 1.0) = 0.0;
uniform float freeze_amount : hint_range(0.0, 1.0) = 0.0;
uniform float alpha_val : hint_range(0.0, 1.0) = 1.0;

// Procedural multi-region anime clothing tinting for segmented base_fighter.glb (enabled only when use_region_palette > 0.5)
uniform float use_region_palette : hint_range(0.0, 1.0) = 0.0;
uniform float forearm_skin_mix : hint_range(0.0, 1.0) = 0.0;
uniform float collar_skin_mix : hint_range(0.0, 1.0) = 0.0;
uniform float bare_chest_skin : hint_range(0.0, 1.0) = 0.0;
uniform float shade_mult : hint_range(0.5, 1.5) = 1.0;
uniform vec4 region_skin_color : source_color = vec4(0.93, 0.72, 0.57, 1.0);
uniform vec4 region_pants_color : source_color = vec4(0.14, 0.17, 0.27, 1.0);
uniform vec4 region_glove_color : source_color = vec4(0.22, 0.22, 0.28, 1.0);
uniform vec4 region_boot_color : source_color = vec4(0.14, 0.13, 0.18, 1.0);
uniform vec4 region_trim_color : source_color = vec4(0.16, 0.16, 0.22, 1.0);

// Cel Shading v2/v3 uniforms (WebGL2 safe defaults)
uniform vec4 shadow_tint : source_color = vec4(0.54, 0.50, 0.74, 1.0);
uniform vec4 key_warm_tint : source_color = vec4(0.98, 0.94, 0.88, 1.0);
uniform float specular_strength : hint_range(0.0, 2.0) = 0.06;
uniform float specular_size : hint_range(0.5, 0.99) = 0.94;
uniform float gradient_strength : hint_range(0.0, 0.5) = 0.14;

// Look-Dev v3 Material Separation & Painterly Cel Controls
// 0.0 = Matte Cloth, 1.0 = Skin, 2.0 = Hair, 3.0 = Metal/Armor
uniform float material_surface_type : hint_range(0.0, 3.0) = 0.0;
uniform sampler2D cloth_ao_tex : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform float use_cloth_ao : hint_range(0.0, 1.0) = 0.0;
uniform float cloth_ao_strength : hint_range(0.0, 1.0) = 0.88;
uniform float cloth_ao_uv_scale : hint_range(0.5, 12.0) = 2.2;
uniform vec4 sss_tint : source_color = vec4(0.95, 0.38, 0.24, 1.0);
uniform float sss_strength : hint_range(0.0, 1.0) = 0.24;
uniform vec4 sky_bounce_tint : source_color = vec4(0.76, 0.86, 1.0, 1.0);
uniform float sky_bounce_strength : hint_range(0.0, 0.5) = 0.12;
uniform vec4 hair_highlight_tint : source_color = vec4(0.90, 0.94, 1.0, 1.0);
uniform float hair_angel_ring_strength : hint_range(0.0, 1.8) = 1.15;

// Anime Cel v4 — Smooth Face Normal Projection (Guilty Gear / Genshin style clean 2D face lighting)
uniform float face_normal_smooth : hint_range(0.0, 1.0) = 0.0;
uniform vec3 face_center_local = vec3(0.0, 0.115, -0.012);
uniform float cel_sharpness : hint_range(0.0, 1.0) = 0.85;

// Optional texture hooks (default disabled = 0.0)
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap;
uniform float use_albedo_tex : hint_range(0.0, 1.0) = 0.0;
uniform sampler2D detail_normal_tex : hint_normal, filter_linear_mipmap, repeat_enable;
uniform float use_detail_normal : hint_range(0.0, 1.0) = 0.0;
uniform float detail_normal_scale : hint_range(0.0, 2.0) = 0.65;
uniform float detail_normal_uv_scale : hint_range(1.0, 24.0) = 8.0;

varying float v_world_up;
varying float v_local_y;
varying vec3 v_obj_norm;
varying vec3 v_smooth_face_view_norm;

void vertex() {
	vec3 wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
	v_world_up = clamp(wn.y * 0.5 + 0.5, 0.0, 1.0);
	v_local_y = clamp(VERTEX.y / 1.68, 0.0, 1.0);
	v_obj_norm = normalize(NORMAL);
	// Smooth ellipsoidal head-center normal in view space so nose/cheek polygons never cast ugly 3D shadows
	vec3 radial = VERTEX - face_center_local;
	radial.y *= 0.72;
	float r_len = max(length(radial), 0.0001);
	v_smooth_face_view_norm = normalize(mat3(MODELVIEW_MATRIX) * (radial / r_len));
}

void fragment() {
	vec3 raw_col = albedo_color.rgb;
	float skin_mask = 0.0;
	float w_cloth_frag = 1.0;
	float w_hair_frag = 0.0;
	float w_metal_frag = 0.0;
	float trim_mask = 0.0;

	if (use_region_palette > 0.5) {
		float w_jacket = clamp(COLOR.r, 0.0, 1.0);
		float w_skin = clamp(COLOR.g, 0.0, 1.0);
		float w_pants = clamp(COLOR.b, 0.0, 1.0);
		float w_glove = clamp(COLOR.a, 0.0, 1.0);
		float w_fore = clamp(UV2.x, 0.0, 1.0);
		float w_trim = clamp(UV2.y, 0.0, 1.0);
		float sum_w = w_jacket + w_skin + w_pants + w_glove + w_fore + w_trim;
		float w_boot = clamp(1.0 - sum_w, 0.0, 1.0);
		float inv_tot = 1.0 / max(sum_w + w_boot, 0.0001);

		vec3 fore_col = mix(albedo_color.rgb * shade_mult, region_skin_color.rgb, forearm_skin_mix);
		float is_upper_collar = step(0.76, v_local_y);
		vec3 trim_col_eff = mix(region_trim_color.rgb * shade_mult, region_skin_color.rgb, collar_skin_mix * is_upper_collar);
		raw_col = (
			albedo_color.rgb * w_jacket +
			region_skin_color.rgb * w_skin +
			region_pants_color.rgb * w_pants +
			region_glove_color.rgb * w_glove +
			fore_col * w_fore +
			trim_col_eff * w_trim +
			region_boot_color.rgb * w_boot
		) * inv_tot;

		skin_mask = clamp((w_skin + w_fore * forearm_skin_mix + w_trim * collar_skin_mix * is_upper_collar + bare_chest_skin * w_jacket) * inv_tot, 0.0, 1.0);
		// Also catch bare-torso skin regions in linear color space (warm to pale skin tones, excluding saturated orange cloth)
		float raw_skin = smoothstep(0.10, 0.22, raw_col.r - raw_col.g)
			* smoothstep(0.03, 0.11, raw_col.g - raw_col.b)
			* smoothstep(0.26, 0.52, raw_col.r)
			* smoothstep(0.06, 0.14, raw_col.b);
		skin_mask = clamp(max(skin_mask, raw_skin), 0.0, 1.0);
		trim_mask = clamp(w_trim * (1.0 - collar_skin_mix * is_upper_collar) * inv_tot, 0.0, 1.0);
		w_cloth_frag = 1.0 - skin_mask;
	} else {
		float w_hair_u = smoothstep(1.35, 1.65, material_surface_type) * (1.0 - smoothstep(2.35, 2.65, material_surface_type));
		float w_metal_u = smoothstep(2.35, 2.65, material_surface_type);
		float w_skin_u = smoothstep(0.35, 0.65, material_surface_type) * (1.0 - smoothstep(1.35, 1.65, material_surface_type));
		float peach_skin = smoothstep(0.10, 0.24, raw_col.r - raw_col.g)
			* smoothstep(0.03, 0.12, raw_col.g - raw_col.b)
			* smoothstep(0.28, 0.54, raw_col.r)
			* smoothstep(0.06, 0.14, raw_col.b);
		float legacy_skin = peach_skin * (1.0 - step(0.24, rim_strength)) * (1.0 - smoothstep(0.35, 0.65, material_surface_type));
		skin_mask = clamp(max(w_skin_u, legacy_skin), 0.0, 1.0) * (1.0 - w_hair_u) * (1.0 - w_metal_u);
		w_hair_frag = w_hair_u;
		w_metal_frag = w_metal_u;
		w_cloth_frag = clamp(1.0 - skin_mask - w_hair_frag - w_metal_frag, 0.0, 1.0);
	}

	if (use_albedo_tex > 0.5) {
		raw_col *= texture(albedo_tex, UV).rgb;
	}

	// Painterly hand-brushed fabric texture + soft neckline/waist/cuff crease AO (Cloth only)
	if (use_cloth_ao > 0.5 && w_cloth_frag > 0.01) {
		vec3 ao_raw = texture(cloth_ao_tex, UV * cloth_ao_uv_scale).rgb;
		// Byte [0.86..1.00] mapped to readable painterly cloth fold shading [0.78..1.03]
		vec3 ao_lifted = mix(vec3(0.78), vec3(1.03), clamp((ao_raw - vec3(0.86)) / 0.14, vec3(0.0), vec3(1.0)));
		raw_col *= mix(vec3(1.0), ao_lifted, cloth_ao_strength * w_cloth_frag);
	}
	if (use_region_palette > 0.5 && w_cloth_frag > 0.01) {
		float neck_ao = 1.0 - 0.08 * exp(-pow((v_local_y - 0.785) / 0.042, 2.0));
		float waist_ao = 1.0 - 0.10 * max(exp(-pow((v_local_y - 0.585) / 0.038, 2.0)), trim_mask * 0.70);
		float cuff_ao = 1.0 - 0.07 * (1.0 - smoothstep(0.06, 0.24, v_local_y));
		float seam_ao = clamp(neck_ao * waist_ao * cuff_ao, 0.80, 1.02);
		raw_col *= mix(1.0, seam_ao, w_cloth_frag);
	}

	if (use_detail_normal > 0.5 && w_cloth_frag > 0.15) {
		NORMAL_MAP = texture(detail_normal_tex, UV * detail_normal_uv_scale).rgb;
		NORMAL_MAP_DEPTH = detail_normal_scale * w_cloth_frag;
	} else {
		NORMAL_MAP = vec3(0.5, 0.5, 1.0);
		NORMAL_MAP_DEPTH = 0.0;
	}

	// Subtle 3D value gradient (grounded lower body, crisp chest/shoulders; gentle on skin)
	float body_grad = (use_region_palette > 0.5) ? mix(v_world_up, v_local_y, 0.65) : v_world_up;
	float grad_mod = mix(1.0 - gradient_strength * 0.52, 1.0 + gradient_strength * 0.36, body_grad);
	raw_col *= mix(grad_mod, 1.0, skin_mask * 0.58);

	float flash_clamped = clamp(flash_amount, 0.0, 1.0);
	vec3 base = mix(raw_col, vec3(0.48, 0.82, 0.94), freeze_amount * 0.68);
	// #10 Fighting-Game Hit-Flash: crisp 4-5F warm-ivory blink (0.36 lift, zero #FFFFFF whiteout, preserves face/cel creases!)
	vec3 hit_tinted = mix(base, vec3(1.0, 0.94, 0.86), 0.36);
	ALBEDO = mix(base, hit_tinted, flash_clamped);

	// Encode surface material type cleanly into ROUGHNESS for light() while keeping METALLIC=0.0 on cloth/skin/hair:
	// Cloth=0.92, Skin=0.72, Hair=0.42, Metal=0.18
	ROUGHNESS = w_cloth_frag * 0.92 + skin_mask * 0.72 + w_hair_frag * 0.42 + w_metal_frag * 0.18;
	METALLIC = w_metal_frag * 0.08;

	float ndv_frag = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float fres = pow(1.0 - ndv_frag, rim_power);
	// Crisp silhouette Fresnel hit-flash rim kick (0.58 peak, zero interior washout!)
	float hit_rim_edge = smoothstep(0.46, 0.82, pow(1.0 - ndv_frag, 3.2));
	vec3 hit_rim_glow = vec3(1.0, 0.90, 0.78) * hit_rim_edge * (flash_clamped * 0.58);
	vec3 freeze_glow = vec3(0.32, 0.72, 0.88) * (fres * 0.85 + 0.14) * freeze_amount;
	EMISSION = hit_rim_glow + freeze_glow;
	EMISSION += vec3(0.0) * alpha_val;
}

void light() {
	// Decode surface type from ROUGHNESS (Metal <0.28, Hair ~0.42, Skin ~0.72, Cloth ~0.92)
	float w_metal = 1.0 - smoothstep(0.22, 0.34, ROUGHNESS);
	float w_hair = smoothstep(0.24, 0.36, ROUGHNESS) * (1.0 - smoothstep(0.50, 0.62, ROUGHNESS));
	float w_skin = smoothstep(0.56, 0.68, ROUGHNESS) * (1.0 - smoothstep(0.78, 0.88, ROUGHNESS));
	float w_cloth = clamp(1.0 - w_metal - w_hair - w_skin, 0.0, 1.0);

	// Smooth anime face normal blend (eliminates harsh 3D polygon shadows across nose/cheeks on heads)
	float f_smooth = clamp(face_normal_smooth, 0.0, 1.0) * w_skin;
	vec3 shade_norm = normalize(mix(NORMAL, normalize(v_smooth_face_view_norm), f_smooth));
	float ndl = dot(shade_norm, LIGHT);
	float ndl_raw = dot(NORMAL, LIGHT);
	float shadow_cut = smoothstep(0.22, 0.44, ATTENUATION);

	// Crisp Strinova / Genshin / ZZZ Cel-Shading 2~3 step bands (unmistakable graphic anime terminator at 2m & 8m!)
	float edge_half = mix(0.055, 0.012, clamp(cel_sharpness, 0.0, 1.0));
	float skin_edge = mix(0.060, 0.016, clamp(cel_sharpness, 0.0, 1.0));
	float eff_half = mix(edge_half, skin_edge, w_skin);
	// Face lit threshold slightly biased (-0.05) so front-lit anime faces stay bright & luminous like 2D illustrations
	float lit_center = mix(0.04, -0.05, f_smooth);
	float band_lit = smoothstep(lit_center - eff_half, lit_center + eff_half, ndl) * shadow_cut;
	// Second bright cel tier (crisp anime key highlight step on cloth/hair/skin)
	float key_center = mix(0.42, 0.36, w_skin);
	float band_key = smoothstep(key_center - eff_half * 1.3, key_center + eff_half * 1.3, ndl) * shadow_cut;
	// Deep ambient-occlusion 3rd shadow accent on deep dark undersides (adds graphic comic punch!)
	float band_deep = 1.0 - smoothstep(-0.44, -0.26, ndl);

	// Normalize light intensity smoothly across Forward+ and WebGL2 (gl_compatibility pre-multiplies LIGHT_COLOR)
	vec3 l_raw = LIGHT_COLOR / PI;
	float l_lum = dot(l_raw, vec3(0.299, 0.587, 0.114));
	vec3 l_col = l_raw * (1.0 / (1.0 + max(l_lum - 0.38, 0.0) * 1.18));

	// Hue-shifted crisp Strinova/Genshin/ZZZ cel shadows per material (never muddy gray!)
	vec3 cloth_shadow = mix(shadow_tint.rgb * 0.84, shadow_tint.rgb * 0.64, band_deep * 0.50);
	vec3 skin_shadow = mix(vec3(0.74, 0.50, 0.56), vec3(0.82, 0.56, 0.62), f_smooth * 0.65);
	vec3 hair_shadow = mix(shadow_tint.rgb * vec3(0.58, 0.60, 0.80), shadow_tint.rgb * vec3(0.42, 0.44, 0.66), band_deep * 0.55);
	vec3 metal_shadow = shadow_tint.rgb * vec3(0.58, 0.64, 0.88);
	vec3 effective_shadow = cloth_shadow * w_cloth + skin_shadow * w_skin + hair_shadow * w_hair + metal_shadow * w_metal;

	// Luminous porcelain skin + punchy anime mid/key steps (crisp graphic contrast at both 2m closeup & 8m battle!)
	vec3 mid_tint = w_skin * vec3(0.94, 0.90, 0.88) + w_hair * vec3(0.88, 0.87, 0.92) + (w_cloth + w_metal) * vec3(0.88, 0.87, 0.91);
	vec3 key_tint = w_skin * vec3(1.02, 0.99, 0.96) + (1.0 - w_skin) * (key_warm_tint.rgb * 1.05);

	vec3 cel_col = mix(effective_shadow, mid_tint, band_lit);
	cel_col = mix(cel_col, key_tint, band_key * mix(0.82, 0.55, w_skin));
	// Soft upper sky bounce light lifting upward shadow/mid planes without muddying cel steps
	float bounce_gate = (1.0 - band_key * 0.82) * mix(0.85, 0.35, w_skin);
	cel_col += sky_bounce_tint.rgb * sky_bounce_strength * smoothstep(0.40, 0.96, v_world_up) * bounce_gate;
	DIFFUSE_LIGHT += l_col * cel_col;

	// Warm Rose-Peach Subsurface Scattering (SSS) ribbon right on the anime skin shadow terminator
	float sss_low = smoothstep(lit_center - 0.14, lit_center - 0.01, ndl);
	float sss_high = 1.0 - smoothstep(lit_center + 0.02, lit_center + 0.16, ndl);
	float sss_band = sss_low * sss_high * shadow_cut;
	float skin_sss_luma = smoothstep(0.08, 0.24, dot(ALBEDO, vec3(0.333333)));
	vec3 sss_glow = vec3(0.98, 0.44, 0.36) * sss_band * (sss_strength / 0.22) * 0.20 * w_skin * skin_sss_luma;
	DIFFUSE_LIGHT += l_col * sss_glow;
	SPECULAR_LIGHT += l_col * sss_tint.rgb * sss_band * (sss_strength * 0.24) * w_skin * skin_sss_luma;

	// Subtle chromatic shadow bounce so darks stay anime-rich instead of muddy grey
	vec3 bounce_tint = mix(vec3(0.018, 0.016, 0.044), vec3(0.028, 0.014, 0.018), w_skin);
	SPECULAR_LIGHT += l_col * (1.0 - band_lit) * bounce_tint;

	vec3 half_vec = normalize(LIGHT + VIEW);
	float ndh = max(dot(NORMAL, half_vec), 0.0);

	// 1) Matte Cloth: crisp subtle anime fold sheen (capped low so fabric stays matte-cel)
	float cloth_sheen = smoothstep(0.68, 0.78, ndh) * band_lit * shadow_cut * 0.055 * min(specular_strength, 0.95);
	vec3 cloth_sheen_col = mix(ALBEDO, vec3(0.96, 0.95, 0.92), 0.35);
	SPECULAR_LIGHT += cloth_sheen_col * l_col * cloth_sheen * w_cloth;

	// 2) Skin: specular = 0.0 (only luminous cel + warm rose SSS above)

	// 3) Hair: Punchy Strinova / ZZZ Stepped Horizontal Angel-Ring Ribbon (crisp graphic anime highlight at 2m & 8m!)
	float strand_jag = 0.036 * cos(v_obj_norm.x * 14.0 + v_obj_norm.z * 5.0) + 0.018 * sin(v_obj_norm.x * 24.0);
	float ring_wave = 0.72 + strand_jag;
	float ring_outer = smoothstep(ring_wave - 0.044, ring_wave - 0.036, v_world_up) * (1.0 - smoothstep(ring_wave + 0.036, ring_wave + 0.044, v_world_up));
	float ring_inner = smoothstep(ring_wave - 0.018, ring_wave - 0.012, v_world_up) * (1.0 - smoothstep(ring_wave + 0.012, ring_wave + 0.018, v_world_up));
	float ring_dir = smoothstep(0.38, 0.45, ndh) * smoothstep(0.00, 0.10, ndl_raw);
	float angel_ring = (ring_outer * 0.28 + ring_inner * 0.64) * ring_dir * shadow_cut;
	vec3 hair_hi_col = mix(ALBEDO * 1.85 + vec3(0.20), hair_highlight_tint.rgb, 0.38);
	SPECULAR_LIGHT += hair_hi_col * l_col * angel_ring * hair_angel_ring_strength * w_hair;

	// 4) Metal / Armor / Blade: razor-crisp 2-step anime metallic specular
	float metal_band = smoothstep(0.74, 0.77, ndh);
	float metal_core = smoothstep(0.89, 0.91, ndh);
	float metal_mask = (metal_band * 0.55 + metal_core * 0.78) * band_lit * shadow_cut;
	vec3 metal_spec_col = mix(vec3(0.95, 0.97, 1.0), ALBEDO * 0.55 + vec3(0.48), 0.35);
	SPECULAR_LIGHT += metal_spec_col * l_col * metal_mask * max(specular_strength, 0.75) * w_metal;

	// Crisp Anime Back-Rim Kick (graphic step edge — pops character silhouettes unmistakably at 8m battle range!)
	float ndv_light = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float fres = pow(1.0 - ndv_light, rim_power);
	float rim_step = smoothstep(0.50, 0.58, fres);
	float dir_gate = smoothstep(-0.18, 0.22, ndl) * shadow_cut;
	float rim_mat_gate = w_cloth * 0.40 + w_skin * mix(0.14, 0.22, f_smooth) + w_hair * 0.56 + w_metal * 0.72;
	SPECULAR_LIGHT += rim_color.rgb * l_col * rim_step * dir_gate * rim_strength * rim_mat_gate;
	// Crisp thin Fresnel hit-feedback rim kick preserving full interior cel shading
	float hit_rim_spec = smoothstep(0.62, 0.88, pow(1.0 - ndv_light, 4.6));
	SPECULAR_LIGHT += vec3(1.0, 0.88, 0.78) * l_col * hit_rim_spec * clamp(flash_amount, 0.0, 1.0) * 0.42;
}
