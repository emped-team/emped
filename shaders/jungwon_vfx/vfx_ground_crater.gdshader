shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never;

// EMPED #10 Ground Bounce Crater Decal Shader (Restrained Fighting-Game Clarity)
// Dark stone fracture lines + subtle amber inner edge highlight that cools & erodes cleanly over 1.1s.

uniform sampler2D mask_tex : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 crack_color : source_color = vec4(0.10, 0.09, 0.12, 1.0);
uniform vec4 rim_tint : source_color = vec4(1.0, 0.63, 0.12, 1.0);
uniform float alpha_max : hint_range(0.0, 1.0) = 0.55;
uniform float progress : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec4 tex = texture(mask_tex, UV);
	float m = tex.a;
	vec2 p = (UV - vec2(0.5)) * 2.0;
	float r = length(p);

	// Subtle impact glow right at touch-down that quickly cools to crisp dark basalt cracks
	float heat = (1.0 - smoothstep(0.0, 0.36, progress)) * (1.0 - smoothstep(0.18, 0.78, r));
	float core_line = smoothstep(0.55, 0.90, m);
	vec3 col = mix(crack_color.rgb, rim_tint.rgb * 1.10, heat * core_line * 0.72);

	// Radial outside-in erosion during final 45% of lifetime
	float erode_t = smoothstep(0.55, 1.0, progress);
	float radial_keep = 1.0 - smoothstep(max(0.05, 1.05 - erode_t * 1.10), max(0.12, 1.18 - erode_t * 1.10), r);
	float life_fade = 1.0 - smoothstep(0.68, 1.0, progress);

	ALBEDO = col;
	ALPHA = clamp(m * alpha_max * radial_keep * life_fade, 0.0, 0.65);
}
