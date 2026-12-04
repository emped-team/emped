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

void vertex() {
	vec3 wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
	v_world_up = clamp(wn.y * 0.5 + 0.5, 0.0, 1.0);
	v_local_y = clamp(VERTEX.y / 1.68, 0.0, 1.0);
	v_obj_norm = normalize(NORMAL);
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
	// 0824_P0 §2-②: Keep 3-tier cel shading, dark hair/cloth contrast & crease volume 100% intact on hit!
	// Proportional warm coral-ivory tint strictly <= 0.15 (never washes dark hair/shorts or pale skin into #FFFFFF).
	vec3 hit_tinted = clamp(base * vec3(1.14, 1.04, 1.00) + vec3(0.024, 0.015, 0.012), vec3(0.0), vec3(0.92));
	ALBEDO = mix(base, hit_tinted, flash_clamped);

	// Encode surface material type cleanly into ROUGHNESS for light() while keeping METALLIC=0.0 on cloth/skin/hair:
	// Cloth=0.92, Skin=0.72, Hair=0.42, Metal=0.18
	ROUGHNESS = w_cloth_frag * 0.92 + skin_mask * 0.72 + w_hair_frag * 0.42 + w_metal_frag * 0.18;
	METALLIC = w_metal_frag * 0.08;

	float ndv_frag = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float fres = pow(1.0 - ndv_frag, rim_power);
	// Razor-thin outer silhouette Fresnel rim kick only (0.0 across interior faces, muscles, folds & bent limbs!)
	float hit_rim_edge = smoothstep(0.64, 0.90, pow(1.0 - ndv_frag, 4.8));
	vec3 hit_rim_glow = vec3(1.0, 0.86, 0.76) * hit_rim_edge * (flash_clamped * 0.28);
	vec3 freeze_glow = vec3(0.32, 0.72, 0.88) * (fres * 0.85 + 0.14) * freeze_amount;
	EMISSION = hit_rim_glow + freeze_glow;
	EMISSION += vec3(0.0) * alpha_val;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float shadow_cut = smoothstep(0.16, 0.52, ATTENUATION);
	// Slightly softer painterly cel brushstroke edge instead of robotic 0.01 hard step
	float band_lit = smoothstep(-0.08, 0.07, ndl) * shadow_cut;
	float band_key = smoothstep(0.32, 0.50, ndl) * shadow_cut;

	// Normalize light intensity smoothly across Forward+ and WebGL2 (gl_compatibility pre-multiplies LIGHT_COLOR)
	vec3 l_raw = LIGHT_COLOR / PI;
	float l_lum = dot(l_raw, vec3(0.299, 0.587, 0.114));
	vec3 l_col = l_raw * (1.0 / (1.0 + max(l_lum - 0.38, 0.0) * 1.18));

	// Decode surface type from ROUGHNESS (Metal <0.28, Hair ~0.42, Skin ~0.72, Cloth ~0.92)
	float w_metal = 1.0 - smoothstep(0.22, 0.34, ROUGHNESS);
	float w_hair = smoothstep(0.24, 0.36, ROUGHNESS) * (1.0 - smoothstep(0.50, 0.62, ROUGHNESS));
	float w_skin = smoothstep(0.56, 0.68, ROUGHNESS) * (1.0 - smoothstep(0.78, 0.88, ROUGHNESS));
	float w_cloth = clamp(1.0 - w_metal - w_hair - w_skin, 0.0, 1.0);

	// Hue-shifted painterly cel shadows per material (saturated cool/warm shifts, never muddy grey)
	vec3 cloth_shadow = shadow_tint.rgb;
	vec3 skin_shadow = mix(vec3(0.54, 0.33, 0.37), shadow_tint.rgb * vec3(1.00, 0.78, 0.82), 0.25);
	vec3 hair_shadow = shadow_tint.rgb * vec3(0.78, 0.80, 0.96);
	vec3 metal_shadow = shadow_tint.rgb * vec3(0.70, 0.74, 0.92);
	vec3 effective_shadow = cloth_shadow * w_cloth + skin_shadow * w_skin + hair_shadow * w_hair + metal_shadow * w_metal;

	// Calibrated mid & key brightness so WebGL2 and Forward+ both render painterly cel volume without clipping
	vec3 mid_tint = w_skin * vec3(0.80, 0.75, 0.72) + (1.0 - w_skin) * vec3(0.84, 0.83, 0.87);
	vec3 key_tint = w_skin * vec3(0.88, 0.83, 0.78) + (1.0 - w_skin) * (key_warm_tint.rgb * 0.95);

	vec3 cel_col = mix(effective_shadow, mid_tint, band_lit);
	cel_col = mix(cel_col, key_tint, band_key);
	// Soft upper sky bounce light lifting upward shadow/mid planes without blowing out key highlights
	float bounce_gate = (1.0 - band_key * 0.78) * mix(1.0, 0.42, w_skin);
	cel_col += sky_bounce_tint.rgb * sky_bounce_strength * smoothstep(0.35, 0.96, v_world_up) * bounce_gate;
	DIFFUSE_LIGHT += l_col * cel_col;

	// Warm Peach-Coral Subsurface Scattering (SSS) glow band on skin shadow terminator (ndl in [-0.14, 0.22])
	float sss_low = smoothstep(-0.18, -0.02, ndl);
	float sss_high = 1.0 - smoothstep(0.08, 0.26, ndl);
	float sss_band = sss_low * sss_high * shadow_cut;
	float skin_sss_luma = smoothstep(0.08, 0.24, dot(ALBEDO, vec3(0.333333)));
	vec3 sss_glow = vec3(0.95, 0.38, 0.24) * sss_band * (sss_strength / 0.22) * 0.22 * w_skin * skin_sss_luma;
	DIFFUSE_LIGHT += l_col * sss_glow;
	SPECULAR_LIGHT += l_col * sss_tint.rgb * sss_band * (sss_strength * 0.28) * w_skin * skin_sss_luma;

	// Subtle chromatic shadow bounce so deep darks/reds stay rich instead of flat grey
	vec3 bounce_tint = mix(vec3(0.018, 0.015, 0.042), vec3(0.022, 0.010, 0.014), w_skin);
	SPECULAR_LIGHT += l_col * (1.0 - band_lit) * bounce_tint;

	vec3 half_vec = normalize(LIGHT + VIEW);
	float ndh = max(dot(NORMAL, half_vec), 0.0);

	// 1) Matte Cloth: zero plastic dot — ultra-soft fabric sheen capped <= 0.06
	float cloth_sheen = smoothstep(0.35, 0.85, ndh) * band_lit * shadow_cut * 0.055 * min(specular_strength, 0.95);
	vec3 cloth_sheen_col = mix(ALBEDO, vec3(0.94, 0.93, 0.90), 0.30);
	SPECULAR_LIGHT += cloth_sheen_col * l_col * cloth_sheen * w_cloth;

	// 2) Skin: specular = 0.0 (only warm SSS above)

	// 3) Hair: subtle directional anime highlight sheen (tinted with hair albedo, NEVER a blinding white crown donut!)
	float ring_wave = 0.69 + 0.045 * cos(v_obj_norm.x * 6.5);
	float ring_band = smoothstep(ring_wave - 0.080, ring_wave - 0.025, v_world_up) * (1.0 - smoothstep(ring_wave + 0.025, ring_wave + 0.080, v_world_up));
	float ring_core = smoothstep(0.56, 0.84, ndh) * smoothstep(0.05, 0.35, ndl);
	float angel_ring = ring_band * ring_core * shadow_cut * 0.32;
	vec3 hair_hi_col = mix(ALBEDO * 1.38 + vec3(0.08), hair_highlight_tint.rgb, 0.22);
	SPECULAR_LIGHT += hair_hi_col * l_col * angel_ring * hair_angel_ring_strength * w_hair;

	// 4) Metal / Armor / Blade: crisp 2-step anime metallic specular
	float metal_band = smoothstep(0.74, 0.78, ndh);
	float metal_core = smoothstep(0.89, 0.92, ndh);
	float metal_mask = (metal_band * 0.55 + metal_core * 0.75) * band_lit * shadow_cut;
	vec3 metal_spec_col = mix(vec3(0.95, 0.97, 1.0), ALBEDO * 0.55 + vec3(0.48), 0.35);
	SPECULAR_LIGHT += metal_spec_col * l_col * metal_mask * max(specular_strength, 0.75) * w_metal;

	// Directional back-rim kick (heavily suppressed on skin/cloth so zero plastic wraparound)
	float ndv_light = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float fres = pow(1.0 - ndv_light, rim_power);
	float rim_step = smoothstep(0.44, 0.64, fres);
	float dir_gate = smoothstep(-0.22, 0.28, ndl) * shadow_cut;
	float rim_mat_gate = w_cloth * 0.22 + w_skin * 0.05 + w_hair * 0.30 + w_metal * 0.58;
	SPECULAR_LIGHT += rim_color.rgb * l_col * rim_step * dir_gate * rim_strength * rim_mat_gate;
	// Crisp thin Fresnel hit-feedback rim kick preserving full interior 3-tier cel shading
	float hit_rim_spec = smoothstep(0.62, 0.88, pow(1.0 - ndv_light, 4.6));
	SPECULAR_LIGHT += vec3(1.0, 0.88, 0.78) * l_col * hit_rim_spec * clamp(flash_amount, 0.0, 1.0) * 0.42;
}
