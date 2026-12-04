shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never;

// EMPED #10 Restrained Fighting-Game Kinetic Ring & Directional Spark Shader
// Supports flat world-space rings (billboard_mode=0) and camera-facing hit sparks (billboard_mode=1).
// Strict visual restraint: crisp edges, center-clear masks, controlled alpha & subtle HDR core.

uniform sampler2D mask_tex : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 primary_color : source_color = vec4(1.0, 0.63, 0.12, 1.0);
uniform vec4 core_color : source_color = vec4(1.0, 0.96, 0.84, 1.0);
uniform float alpha_max : hint_range(0.0, 1.0) = 0.50;
uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform float spin_angle : hint_range(-6.283185, 6.283185) = 0.0;
uniform float spin_speed : hint_range(-8.0, 8.0) = 0.0;
uniform float billboard_mode : hint_range(0.0, 1.0) = 0.0;
uniform float hdr_core_boost : hint_range(0.8, 1.65) = 1.18;

void vertex() {
	if (billboard_mode > 0.5) {
		float c = cos(spin_angle);
		float s = sin(spin_angle);
		vec3 v = VERTEX;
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
	vec2 p = UV - vec2(0.5);
	float rot = (billboard_mode > 0.5) ? 0.0 : (spin_angle + TIME * spin_speed);
	float c = cos(rot);
	float s = sin(rot);
	vec2 rot_uv = vec2(p.x * c - p.y * s, p.x * s + p.y * c) + vec2(0.5);

	float in_bounds = step(0.0, rot_uv.x) * step(rot_uv.x, 1.0) * step(0.0, rot_uv.y) * step(rot_uv.y, 1.0);
	vec4 tex = texture(mask_tex, clamp(rot_uv, vec2(0.0), vec2(1.0)));
	float m = tex.a * in_bounds;

	// Crisp 2-tone kinetic cel fill: bright core inside dense strokes, primary tint on tapered rim
	float core_w = smoothstep(0.68, 0.92, m);
	vec3 col = mix(primary_color.rgb, core_color.rgb * clamp(hdr_core_boost, 0.85, 1.55), core_w * 0.65);

	// Smooth lifetime fade-out (quick snap in, clean fade out)
	float fade_in = smoothstep(0.0, 0.08, progress + 0.08);
	float fade_out = 1.0 - smoothstep(0.32, 1.0, progress);
	float a = clamp(m * alpha_max * fade_in * fade_out, 0.0, 0.78);

	ALBEDO = col;
	ALPHA = a;
}
