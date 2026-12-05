shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never;

// Auto reach VFX (pressure rings / grit puffs) drawn from vfx_mask_forge.gd masks, in the jungwon_vfx restraint
// rules: hollow centres, alpha <= 0.55, 2-tone cel fill + a thin dark keyline for value contrast (no whiteout),
// and a hard-edged erosion (pieces break off, thinnest first) instead of a plastic alpha fade.
// Mask channels are DATA (A coverage, R tone, G erosion order), so the sampler is not source_color.

uniform sampler2D mask_tex : filter_linear_mipmap, repeat_disable;
uniform vec4 primary_color : source_color = vec4(0.14, 0.90, 1.0, 1.0);
uniform vec4 core_color : source_color = vec4(0.94, 0.99, 1.0, 1.0);
uniform vec4 rim_color : source_color = vec4(0.04, 0.22, 0.26, 1.0);
uniform float alpha_max : hint_range(0.0, 1.0) = 0.48;
uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform float erode_from : hint_range(0.0, 1.0) = 0.30;
uniform float spin_angle = 0.0;
uniform float spin_speed = 0.0;
uniform float billboard_mode : hint_range(0.0, 1.0) = 0.0;  // 0 = oriented plane (PlaneMesh), 1 = Y-locked camera-facing quad
uniform float flip_x : hint_range(0.0, 1.0) = 0.0;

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

void fragment() {
	vec2 uv = UV;
	if (flip_x > 0.5) {
		uv.x = 1.0 - uv.x;
	}
	if (billboard_mode < 0.5) {
		float rot = spin_angle + progress * spin_speed;
		float c = cos(rot);
		float s = sin(rot);
		vec2 p = uv - vec2(0.5);
		uv = vec2(p.x * c - p.y * s, p.x * s + p.y * c) + vec2(0.5);
	}
	float in_bounds = step(0.0, uv.x) * step(uv.x, 1.0) * step(0.0, uv.y) * step(uv.y, 1.0);
	vec4 m = texture(mask_tex, clamp(uv, vec2(0.0), vec2(1.0)));
	float cov = m.a * in_bounds;
	float tone = m.r;

	// erosion threshold sweeps up through the order channel once the mark has had its moment
	float e = smoothstep(erode_from, 1.0, progress) * 1.08;
	float keep = smoothstep(e - 0.035, e + 0.035, m.g + 0.02);

	vec3 col = mix(rim_color.rgb, primary_color.rgb, smoothstep(0.14, 0.44, tone));
	col = mix(col, core_color.rgb, smoothstep(0.66, 0.96, tone) * 0.75);
	float snap_in = smoothstep(0.0, 0.04, progress + 0.015);

	ALBEDO = col;
	ALPHA = clamp(cov * keep * snap_in * alpha_max, 0.0, 0.60);
}
