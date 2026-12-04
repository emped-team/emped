shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never;

// EMPED #10 Restrained 4x4 Center-Clear Ground Dust Ring Flipbook Shader
// Smoothly cross-fades across 16 frames with strict alpha cap (<= 0.42) so fighter poses stay 100% crisp.

uniform sampler2D flipbook_tex : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 tint_color : source_color = vec4(0.92, 0.90, 0.86, 1.0);
uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform float alpha_max : hint_range(0.0, 1.0) = 0.42;
uniform float spin_angle : hint_range(-6.283185, 6.283185) = 0.0;

vec4 sample_cell(vec2 uv, float cell_idx) {
	float idx = clamp(cell_idx, 0.0, 15.0);
	float col = mod(idx, 4.0);
	float row = floor(idx / 4.0);
	vec2 cell_uv = (vec2(col, row) + clamp(uv, vec2(0.004), vec2(0.996))) * 0.25;
	return texture(flipbook_tex, cell_uv);
}

void fragment() {
	vec2 p = UV - vec2(0.5);
	float c = cos(spin_angle);
	float s = sin(spin_angle);
	vec2 rot_uv = vec2(p.x * c - p.y * s, p.x * s + p.y * c) + vec2(0.5);
	float in_bounds = step(0.0, rot_uv.x) * step(rot_uv.x, 1.0) * step(0.0, rot_uv.y) * step(rot_uv.y, 1.0);

	float f = clamp(progress, 0.0, 1.0) * 15.0;
	float f0 = floor(f);
	float f1 = min(15.0, f0 + 1.0);
	float blend = fract(f);

	vec4 s0 = sample_cell(rot_uv, f0);
	vec4 s1 = sample_cell(rot_uv, f1);
	vec4 tex = mix(s0, s1, blend);

	float life_fade = 1.0 - smoothstep(0.75, 1.0, progress);
	ALBEDO = tex.rgb * tint_color.rgb;
	ALPHA = clamp(tex.a * in_bounds * alpha_max * life_fade, 0.0, 0.48);
}
