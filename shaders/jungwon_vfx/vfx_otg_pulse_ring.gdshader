shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never;

// EMPED #10 DOWNED_OTG_PICKUP & WAKEUP_INVULN Tactical Floor Pulse Ring Shader
// Center >= 70% completely transparent; subtle pulsing dashed+chevron ring with optional remaining-window arc gauge.

uniform sampler2D mask_tex : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 primary_color : source_color = vec4(0.18, 0.91, 0.61, 1.0);
uniform vec4 core_color : source_color = vec4(0.84, 1.0, 0.92, 1.0);
uniform float alpha_max : hint_range(0.0, 1.0) = 0.48;
uniform float remain_ratio : hint_range(0.0, 1.0) = 1.0;
uniform float pulse_hz : hint_range(0.0, 8.0) = 2.2;
uniform float rot_speed : hint_range(-4.0, 4.0) = 0.45;
uniform float fade_alpha : hint_range(0.0, 1.0) = 1.0;
uniform float use_arc_gauge : hint_range(0.0, 1.0) = 1.0;

void fragment() {
	vec2 p = UV - vec2(0.5);
	float ang = TIME * rot_speed;
	float c = cos(ang);
	float s = sin(ang);
	vec2 rot_uv = vec2(p.x * c - p.y * s, p.x * s + p.y * c) + vec2(0.5);

	float in_bounds = step(0.0, rot_uv.x) * step(rot_uv.x, 1.0) * step(0.0, rot_uv.y) * step(rot_uv.y, 1.0);
	float m = texture(mask_tex, clamp(rot_uv, vec2(0.0), vec2(1.0))).a * in_bounds;

	// Subtle 2.2Hz pulse + remaining OTG time radial wipe (keeps 4 chevrons gently readable until expiry)
	float pulse = 0.80 + 0.20 * sin(TIME * 6.2831853 * pulse_hz);
	float gauge_mask = 1.0;
	if (use_arc_gauge > 0.5) {
		float theta = atan(p.y, p.x); // -PI..PI
		float norm_a = fract((theta + 1.5707963) / 6.2831853);
		float active_arc = 1.0 - smoothstep(max(0.0, remain_ratio - 0.04), remain_ratio + 0.01, norm_a);
		// Expired portion dims to 22% so player reads exact countdown without losing ring silhouette
		gauge_mask = mix(0.22, 1.0, active_arc);
	}

	float hi = smoothstep(0.62, 0.90, m);
	vec3 col = mix(primary_color.rgb, core_color.rgb * 1.12, hi * 0.55);

	ALBEDO = col;
	ALPHA = clamp(m * alpha_max * pulse * gauge_mask * fade_alpha, 0.0, 0.62);
}
