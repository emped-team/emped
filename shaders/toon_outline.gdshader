shader_type spatial;
render_mode cull_front, unshaded;

// Anime Color-Linked Screen-Space Constant-Pixel Ink Outline v5 (Strinova / Genshin / ZZZ Standard):
// - True FOV + Distance compensated constant pixel width (~1.7px~2.6px from 1.5m MyPage closeup through 8m~14m battle!)
// - Deep warm sepia-plum ink on skin, rich deep indigo-black ink on hair & outfits (never washed-out light brown)
// - Crack-free UV2 octahedral smooth normals + interior facial brow/nostril discard + distance-scaled Z-bias

uniform vec4 outline_color : source_color = vec4(0.05, 0.04, 0.09, 1.0);
uniform vec4 skin_outline_color : source_color = vec4(0.14, 0.07, 0.08, 1.0);
uniform vec4 surface_albedo_hint : source_color = vec4(0.5, 0.5, 0.5, 1.0);
uniform float albedo_blend : hint_range(0.0, 0.65) = 0.0;
uniform float outline_width : hint_range(0.0, 0.06) = 0.014;
uniform float distance_scale_strength : hint_range(0.0, 1.0) = 1.0;
// Crack-free UV-seam smooth outline normal baked via octahedral encoding into UV2 (0% PBR albedo impact!)
uniform float use_smooth_normal_uv2 : hint_range(0.0, 1.0) = 0.0;
// Optional smooth normal from COLOR.rgb (legacy/external asset fallback)
uniform float use_smooth_normal_color : hint_range(0.0, 1.0) = 0.0;
// View-away Z-bias in meters to prevent hair/head backface hull from poking onto the front face
uniform float z_bias : hint_range(0.0, 0.02) = 0.0012;
// Soft attenuation on central facial interior (nostrils/lips/eyes) while keeping jawline & ears razor-crisp
uniform float face_feature_thin : hint_range(0.0, 1.0) = 0.0;

uniform float use_region_palette : hint_range(0.0, 1.0) = 0.0;
uniform float forearm_skin_mix : hint_range(0.0, 1.0) = 0.0;
uniform float collar_skin_mix : hint_range(0.0, 1.0) = 0.0;
uniform float bare_chest_skin : hint_range(0.0, 1.0) = 0.0;

varying float v_skin_line_w;
varying float v_face_pos_cut;
varying vec3 v_smooth_view_nrm;

vec3 _decode_oct_uv2(vec2 uv) {
	vec2 e = uv * 2.0 - 1.0;
	vec3 n = vec3(e.x, e.y, 1.0 - abs(e.x) - abs(e.y));
	if (n.z < 0.0) {
		n.xy = (1.0 - abs(n.yx)) * vec2(n.x >= 0.0 ? 1.0 : -1.0, n.y >= 0.0 ? 1.0 : -1.0);
	}
	float len_n = max(length(n), 0.0001);
	return n / len_n;
}

void vertex() {
	float skin_w = 0.0;
	if (use_region_palette > 0.5) {
		float w_jacket = clamp(COLOR.r, 0.0, 1.0);
		float w_skin = clamp(COLOR.g, 0.0, 1.0);
		float w_fore = clamp(UV2.x, 0.0, 1.0);
		float w_trim = clamp(UV2.y, 0.0, 1.0);
		float local_y = clamp(VERTEX.y / 1.68, 0.0, 1.0);
		float is_upper_collar = step(0.76, local_y);
		skin_w = clamp(w_skin + w_fore * forearm_skin_mix + w_trim * collar_skin_mix * is_upper_collar + bare_chest_skin * w_jacket, 0.0, 1.0);
	}
	v_skin_line_w = skin_w;

	vec3 extrude_norm = normalize(NORMAL);
	float mask_w = 1.0;
	if (use_smooth_normal_uv2 > 0.5) {
		extrude_norm = _decode_oct_uv2(UV2);
	} else if (use_smooth_normal_color > 0.5) {
		vec3 cn = COLOR.rgb * 2.0 - 1.0;
		if (length(cn) > 0.05) {
			extrude_norm = normalize(cn);
			mask_w = clamp(COLOR.a, 0.25, 1.0);
		}
	}

	// Suppress & discard backface outline cleanly on front facial interior (brow ridges/nostrils/eyelids/lips)
	// using 3D position + view-facing check so folded brow micro-triangles NEVER dot the bald forehead,
	// while jawline, chin, cheeks, ears, and 90-deg nose/forehead silhouette stay 100% razor-crisp manga ink!
	float face_pos_cut = 0.0;
	if (face_feature_thin > 0.01) {
		float in_x = 1.0 - smoothstep(0.052, 0.076, abs(VERTEX.x));
		float in_y = smoothstep(0.018, 0.036, VERTEX.y) * (1.0 - smoothstep(0.165, 0.188, VERTEX.y));
		float in_z = smoothstep(0.022, 0.044, VERTEX.z);
		face_pos_cut = in_x * in_y * in_z * face_feature_thin;
		mask_w *= mix(1.0, 0.0, face_pos_cut);
	}
	v_face_pos_cut = face_pos_cut;
	v_smooth_view_nrm = normalize(mat3(MODELVIEW_MATRIX) * extrude_norm);

	vec3 world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 cam_pos = INV_VIEW_MATRIX[3].xyz;
	float cam_dist = length(cam_pos - world_pos);
	// True Strinova / Genshin / ZZZ Screen-Space Constant Pixel Width with FOV & Distance Compensation:
	// meters_per_px = (2.0 * cam_dist) / (cot(FOV/2) * viewport_height)
	float proj_y = max(abs(PROJECTION_MATRIX[1][1]), 0.45);
	float vp_h = max(VIEWPORT_SIZE.y, 480.0);
	float meters_per_px = (2.0 * max(cam_dist, 0.25)) / (proj_y * vp_h);
	// Normalize legacy outline_width (0.0085 head, 0.010 hair, 0.013~0.017 body) into crisp screen-space pixels:
	// Slightly finer at tight closeups (1.6~2.1px), bold & unmistakable at 7m~14m gameplay battle camera (2.0~2.8px)!
	float dist_t = smoothstep(1.4, 8.0, cam_dist);
	float dpi_scale = clamp(vp_h / 900.0, 0.85, 1.40);
	float width_ratio = clamp(outline_width / 0.013, 0.45, 1.65);
	float target_px = clamp(width_ratio * mix(1.90, 2.65, dist_t), 1.35, 3.35) * dpi_scale;
	// World-space safety bounds: never drops sub-pixel invisible at 8-14m, never balloons into blobs at 30m+
	float ss_world_w = clamp(meters_per_px * target_px, outline_width * 0.14, outline_width * 2.85);
	float legacy_world_w = outline_width * 0.82 * clamp(pow(cam_dist / 14.0, 0.72), 0.20, 1.32);
	float eff_world_w = mix(legacy_world_w, ss_world_w, distance_scale_strength);
	// Normalize against object scale so colossal awakenings do not inflate outlines in local space
	float obj_scale = clamp((length(MODEL_MATRIX[0].xyz) + length(MODEL_MATRIX[1].xyz) + length(MODEL_MATRIX[2].xyz)) * 0.333333, 0.35, 4.0);
	float skin_thin = mix(1.0, 0.84, skin_w);
	float adapted_width = (eff_world_w * skin_thin * mask_w) / obj_scale;
	VERTEX += extrude_norm * adapted_width;

	// Distance-proportional view-away Z-bias so bold 8m outlines stay cleanly behind bangs/eyes/face!
	if (z_bias > 0.00001) {
		vec3 to_cam_world = normalize(cam_pos - world_pos);
		vec3 to_cam_local = normalize(transpose(mat3(MODEL_MATRIX)) * to_cam_world);
		float zb_ratio = clamp(eff_world_w / max(outline_width, 0.001), 0.35, 2.60);
		VERTEX -= to_cam_local * ((z_bias * zb_ratio) / obj_scale);
	}
}

void fragment() {
	// Discard interior front-face brow/crease backface fragments while preserving silhouette outlines (ndv near 0)!
	float view_facing = abs(dot(normalize(v_smooth_view_nrm), normalize(VIEW)));
	if (v_face_pos_cut > 0.45 && view_facing > 0.24) {
		discard;
	}
	// Strinova / ZZZ deep warm color-linked ink (deepen washed-out caller inks so lines pop boldly at 8m!)
	vec3 deep_indigo_ink = vec3(0.05, 0.04, 0.09);
	vec3 deep_skin_ink = vec3(0.14, 0.07, 0.08);
	float near_black = 1.0 - smoothstep(0.002, 0.014, dot(outline_color.rgb, vec3(0.333333)));
	vec3 base_ink = mix(outline_color.rgb, max(outline_color.rgb, deep_indigo_ink), near_black);
	// Keep bright sepia/brown caller inks bold & punchy instead of pale translucent lines
	float ink_luma = dot(base_ink, vec3(0.299, 0.587, 0.114));
	float deepen = smoothstep(0.12, 0.26, ink_luma);
	base_ink = mix(base_ink, base_ink * 0.62, deepen * 0.75);
	vec3 harmonized = mix(base_ink, max(surface_albedo_hint.rgb * 0.16, deep_indigo_ink * 0.85), albedo_blend);
	vec3 skin_eff = min(skin_outline_color.rgb, vec3(0.18, 0.09, 0.10));
	skin_eff = mix(skin_eff, deep_skin_ink, 0.45);
	ALBEDO = mix(harmonized, skin_eff, v_skin_line_w);
}
