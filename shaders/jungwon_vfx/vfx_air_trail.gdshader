shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never;

// EMPED #10 Restrained Kinetic Slash & Airborne Launch Streak Shader
// Crisp leading edge + clean tapered tail using vfx_slash_trail_mask.png.

uniform sampler2D mask_tex : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 primary_color : source_color = vec4(0.14, 0.90, 1.0, 1.0);
uniform vec4 core_color : source_color = vec4(0.94, 0.99, 1.0, 1.0);
uniform float alpha_max : hint_range(0.0, 1.0) = 0.48;
uniform float progress : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec4 tex = texture(mask_tex, UV);
	float m = tex.a;

	// Wipe cleanly from tail (UV.x=0) toward tip (UV.x=1) as progress advances
	float wipe = smoothstep(progress * 0.85 - 0.12, progress * 0.85 + 0.14, UV.x);
	float fade_out = 1.0 - smoothstep(0.45, 1.0, progress);
	float core_w = smoothstep(0.65, 0.92, m) * smoothstep(0.35, 0.92, UV.x);

	ALBEDO = mix(primary_color.rgb, core_color.rgb * 1.15, core_w * 0.65);
	ALPHA = clamp(m * wipe * fade_out * alpha_max, 0.0, 0.62);
}
