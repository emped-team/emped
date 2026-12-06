shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, diffuse_toon, specular_disabled;

// ============================================================================
// EMPED Anime Cel Avatar Shader (Genshin Impact / Strinova / ZZZ Standard)
// Constitution #5:
//   - Sharp 2-step Toon Ramp + saturation-shifted shadow tint (no muddy grey)
//   - Spherical Face Normal Flattening (0% blotchy facial polygon shadows)
//   - Hair Angel-Ring Anisotropic Specular + full Albedo color tinting
//   - Crisp Fresnel Rim Light + Alpha-Scissor support for anime eyes/brows/hair
// ============================================================================

group_uniforms surface;
// 0 = Body/Skin, 1 = Face, 2 = Hair, 3 = Cloth/Outfit/Weapon
uniform int surface_mode = 0;
uniform vec4 albedo_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform float use_albedo_tex : hint_range(0.0, 1.0) = 0.0;
uniform float use_alpha_scissor : hint_range(0.0, 1.0) = 0.0;
uniform float alpha_scissor_threshold : hint_range(0.05, 0.95) = 0.45;

group_uniforms toon_shading;
uniform vec4 shadow_tint : source_color = vec4(0.84, 0.70, 0.72, 1.0);
uniform float cel_threshold : hint_range(-0.4, 0.5) = 0.08;
uniform float cel_softness : hint_range(0.005, 0.25) = 0.035;
uniform float shadow_saturation_boost : hint_range(0.0, 0.45) = 0.16;
uniform float ambient_floor : hint_range(0.25, 0.85) = 0.56;

group_uniforms face_spherical_normal;
uniform vec3 face_center_local = vec3(0.0, 1.48, 0.01);
uniform float face_normal_flatten : hint_range(0.0, 1.0) = 0.88;
uniform sampler2D face_decal_tex : source_color, filter_linear_mipmap, repeat_disable;
uniform float use_face_decal : hint_range(0.0, 1.0) = 0.0;

group_uniforms hair_angel_ring;
uniform vec4 hair_albedo_tint : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float hair_recolor_strength : hint_range(0.0, 1.0) = 0.0;
uniform float angel_ring_strength : hint_range(0.0, 1.5) = 0.72;
uniform float angel_ring_height : hint_range(0.0, 1.0) = 0.62;
uniform float angel_ring_width : hint_range(0.02, 0.30) = 0.095;
uniform vec4 angel_ring_color : source_color = vec4(1.0, 0.96, 0.92, 1.0);

group_uniforms rim_light;
uniform vec4 rim_color : source_color = vec4(1.0, 0.97, 0.95, 1.0);
uniform float rim_strength : hint_range(0.0, 1.0) = 0.22;
uniform float rim_power : hint_range(1.5, 8.0) = 3.8;

varying vec3 v_local_pos;
varying vec3 v_sphere_normal_view;
varying vec2 v_uv;

void vertex() {
	v_local_pos = VERTEX;
	v_uv = UV;
	// Compute smooth radial normal from head center for spherical anime face shading
	vec3 radial_local = normalize(VERTEX - face_center_local + vec3(0.0, 0.0, 0.0001));
	v_sphere_normal_view = normalize((MODELVIEW_MATRIX * vec4(radial_local, 0.0)).xyz);
}

void fragment() {
	vec4 tex_col = (use_albedo_tex > 0.5) ? texture(albedo_tex, v_uv) : vec4(1.0);
	float final_alpha = tex_col.a * albedo_color.a;

	if (use_alpha_scissor > 0.5 && final_alpha < alpha_scissor_threshold) {
		discard;
	}

	vec3 base_rgb = tex_col.rgb * albedo_color.rgb;

	// Single-mesh universal hair color customization (Constitution #3)
	if (surface_mode == 2 && hair_recolor_strength > 0.01) {
		float lum = clamp(dot(tex_col.rgb, vec3(0.299, 0.587, 0.114)), 0.08, 1.0);
		// Normalize mid-luminance so dark/bright base VRoid hair textures recolor cleanly
		float shaped_lum = clamp(pow(lum, 0.62) * 1.18, 0.22, 1.12);
		vec3 recolored = hair_albedo_tint.rgb * shaped_lum;
		base_rgb = mix(base_rgb, recolored, hair_recolor_strength);
	}

	// Crisp 2K cel face decal overlay (Constitution #3)
	if (surface_mode == 1 && use_face_decal > 0.5) {
		vec4 decal = texture(face_decal_tex, v_uv);
		base_rgb = mix(base_rgb, decal.rgb, decal.a);
	}

	ALBEDO = base_rgb;
	ROUGHNESS = 0.96;
	METALLIC = 0.0;
	SPECULAR = 0.0;
}

void light() {
	// Spherical normal flattening for anime Face so polygon shadows never blotch nose/cheeks
	vec3 n_shade = NORMAL;
	if (surface_mode == 1 && face_normal_flatten > 0.01) {
		n_shade = normalize(mix(NORMAL, normalize(v_sphere_normal_view), face_normal_flatten));
	}

	float ndl = dot(n_shade, LIGHT);
	float atten_shadow = smoothstep(0.15, 0.85, ATTENUATION);
	float lit_val = ndl * atten_shadow;

	// Sharp 2-step anime cel ramp
	float band = smoothstep(cel_threshold - cel_softness, cel_threshold + cel_softness, lit_val);

	// Saturation-shifted anime shadow color (warm peach for skin/face, cool slate for hair/cloth)
	vec3 s_tint = shadow_tint.rgb;
	if (surface_mode == 0 || surface_mode == 1) {
		s_tint = vec3(0.86, 0.67, 0.64);
	} else if (surface_mode == 2) {
		s_tint = vec3(0.64, 0.62, 0.76);
	} else {
		s_tint = vec3(0.68, 0.70, 0.78);
	}
	vec3 shadow_rgb = ALBEDO * s_tint;
	vec3 lit_rgb = ALBEDO;
	vec3 cel_diffuse = mix(shadow_rgb, lit_rgb, band);

	// Calibrated Forward+ energy (prevents over-exposure blowouts so 2-step cel ramp & warm skin tone stay crisp!)
	vec3 contrib = cel_diffuse * LIGHT_COLOR * mix(ambient_floor * 0.72, 1.0, band) * 0.48;

	// Hair Angel-Ring Anisotropic Specular (Constitution #5)
	if (surface_mode == 2 && angel_ring_strength > 0.01) {
		vec3 half_vec = normalize(LIGHT + VIEW);
		float v_band = exp(-pow((v_uv.y - angel_ring_height) / max(0.015, angel_ring_width), 2.0));
		float strand_shimmer = 0.68 + 0.32 * sin(v_uv.x * 96.0 + v_uv.y * 10.0);
		float spec_ndh = smoothstep(0.55, 0.85, dot(normalize(NORMAL), half_vec));
		float ring_mask = v_band * spec_ndh * strand_shimmer * band;
		contrib += angel_ring_color.rgb * ring_mask * angel_ring_strength * 0.34 * LIGHT_COLOR;
	}

	// Crisp Silhouette Rim Light
	if (rim_strength > 0.005) {
		float fresnel = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), rim_power);
		float rim_mask = smoothstep(0.34, 0.74, fresnel) * smoothstep(-0.20, 0.55, ndl);
		contrib += rim_color.rgb * rim_mask * rim_strength * 0.36 * LIGHT_COLOR;
	}

	DIFFUSE_LIGHT += contrib;
}
