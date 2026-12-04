shader_type spatial;
render_mode diffuse_toon, specular_toon;

// Anime Sky Colosseum (stage_mode = 0.0) & Cyberpunk Wet-Slate Rooftop (stage_mode = 1.0)
// v2: Mid-value travertine & ancient bronze-gold medallions (zero white paper-plate glare!),
// optional artist albedo/normal texture hooks, and crisp 3-band cool-shadow cel lighting.

uniform float stage_mode : hint_range(0.0, 1.0) = 0.0;
uniform float medallion_tier : hint_range(0.0, 2.0) = 0.0;
uniform float half_x = 16.5;
uniform float half_z = 12.5;

// Sky Colosseum palette (calm theatrical travertine, grounded slate-mortar & muted bronze-gold inlays)
uniform vec4 stone_light : source_color = vec4(0.54, 0.49, 0.41, 1.0);
uniform vec4 stone_mid : source_color = vec4(0.44, 0.39, 0.33, 1.0);
uniform vec4 stone_warm : source_color = vec4(0.49, 0.43, 0.35, 1.0);
uniform vec4 mortar_color : source_color = vec4(0.20, 0.17, 0.14, 1.0);
uniform vec4 gold_inlay : source_color = vec4(0.70, 0.56, 0.25, 1.0);
uniform vec4 bronze_inlay : source_color = vec4(0.47, 0.35, 0.20, 1.0);
uniform vec4 danger_crimson : source_color = vec4(0.56, 0.20, 0.18, 1.0);

// Rooftop Ring palette (calm wet slate concrete + muted dusk teal/rose trim + weathered amber safety paint)
uniform vec4 roof_slate_a : source_color = vec4(0.24, 0.255, 0.32, 1.0);
uniform vec4 roof_slate_b : source_color = vec4(0.19, 0.205, 0.265, 1.0);
uniform vec4 roof_mortar : source_color = vec4(0.10, 0.11, 0.15, 1.0);
uniform vec4 neon_cyan : source_color = vec4(0.28, 0.56, 0.66, 1.0);
uniform vec4 neon_magenta : source_color = vec4(0.64, 0.30, 0.44, 1.0);
uniform vec4 hazard_yellow : source_color = vec4(0.70, 0.56, 0.26, 1.0);

// Optional texture hooks (bound automatically when assets/textures/arena/*.png exist)
uniform sampler2D stone_albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform float use_stone_albedo_tex : hint_range(0.0, 1.0) = 0.0;
uniform sampler2D stone_normal_tex : hint_normal, filter_linear_mipmap, repeat_enable;
uniform float use_stone_normal_tex : hint_range(0.0, 1.0) = 0.0;
uniform sampler2D stone_roughness_tex : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform float use_stone_roughness_tex : hint_range(0.0, 1.0) = 0.0;
uniform sampler2D roof_albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform float use_roof_albedo_tex : hint_range(0.0, 1.0) = 0.0;
uniform sampler2D roof_normal_tex : hint_normal, filter_linear_mipmap, repeat_enable;
uniform float use_roof_normal_tex : hint_range(0.0, 1.0) = 0.0;
uniform float tex_uv_scale : hint_range(0.05, 1.0) = 0.18;
uniform float roof_tex_uv_scale : hint_range(0.05, 1.0) = 0.25;

varying vec3 v_world_pos;
varying vec3 v_world_normal;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.23);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float fbm2(vec2 p) {
	float v = vnoise(p) * 0.62;
	v += vnoise(p * 2.13 + vec2(4.7, 1.9)) * 0.38;
	return v;
}

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_world_normal = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	vec3 wp = v_world_pos;
	vec3 wn = normalize(v_world_normal);
	float is_top = smoothstep(0.45, 0.72, wn.y);

	vec3 final_albedo = stone_mid.rgb;
	vec3 final_emit = vec3(0.0);
	float final_rough = 0.66;
	float final_metal = 0.08;
	vec3 final_nrm = vec3(0.5, 0.5, 1.0);
	float final_nrm_depth = 0.0;

	if (stage_mode < 0.5) {
		// === SKY COLOSSEUM: Mid-Value Sunlit Travertine, Deep Mortar & Gold-Bronze Medallions ===
		if (is_top > 0.5) {
			vec2 xz = wp.xz;
			float r = length(xz);
			float ang = atan(xz.y, xz.x);
			float ang_norm = (ang + 3.14159265) / 6.2831853;

			// 1) Concentric radial flagstones (tighter refined masonry for CenterRingInner / Outer)
			float ring_step = (medallion_tier > 1.5) ? 1.32 : 1.76;
			float ring_idx = floor(r / ring_step);
			float r_local = fract(r / ring_step);
			float segs = max(8.0, floor((ring_idx + 1.5) * 8.0));
			float ang_stagger = mod(ring_idx, 2.0) * 0.5;
			float a_scaled = ang_norm * segs + ang_stagger;
			float seg_idx = floor(a_scaled);
			float a_local = fract(a_scaled);

			float r_edge = min(r_local, 1.0 - r_local);
			float a_edge = min(a_local, 1.0 - a_local);
			float seam_r = 1.0 - smoothstep(0.018, 0.055, r_edge);
			float seam_a = 1.0 - smoothstep(0.015, 0.046, a_edge);
			float radial_seam = max(seam_r, seam_a);
			float radial_bevel = smoothstep(0.045, 0.145, r_edge) * smoothstep(0.038, 0.125, a_edge);
			float radial_edge_min = min(r_edge, a_edge);
			float radial_chamfer = smoothstep(0.025, 0.062, radial_edge_min) * (1.0 - smoothstep(0.072, 0.150, radial_edge_min));
			float radial_id = hash21(vec2(ring_idx * 7.3, seg_idx * 3.1));

			// 2) Running-bond ashlar flagstones for outer colosseum deck (aligned to texture when present)
			vec2 stone_uv = xz * tex_uv_scale;
			vec2 grid_uv = xz * vec2(0.48, 0.64);
			float row_id = floor(grid_uv.y);
			grid_uv.x += mod(row_id, 2.0) * 0.5;
			vec2 cell_id = floor(grid_uv);
			vec2 cell_f = fract(grid_uv);
			float gx = min(cell_f.x, 1.0 - cell_f.x);
			float gy = min(cell_f.y, 1.0 - cell_f.y);
			float edge_min = min(gx, gy);
			float proc_ashlar_seam = 1.0 - smoothstep(0.024, 0.068, edge_min);
			float proc_ashlar_bevel = smoothstep(0.055, 0.175, edge_min);
			float proc_ashlar_chamfer = smoothstep(0.032, 0.072, edge_min) * (1.0 - smoothstep(0.085, 0.175, edge_min));
			float ashlar_id = hash21(cell_id + vec2(11.3, 5.7));

			float tex_rough_sample = (use_stone_roughness_tex > 0.5) ? texture(stone_roughness_tex, stone_uv).r : 0.68;
			float tex_mortar = (use_stone_roughness_tex > 0.5) ? smoothstep(0.80, 0.94, tex_rough_sample) : 0.0;
			float tex_chamfer = (use_stone_roughness_tex > 0.5) ? smoothstep(0.64, 0.79, tex_rough_sample) * (1.0 - tex_mortar) : 0.0;

			float has_tex_grid = step(0.5, use_stone_albedo_tex);
			float ashlar_seam = mix(proc_ashlar_seam, tex_mortar * 0.92, has_tex_grid);
			float ashlar_bevel = mix(proc_ashlar_bevel, 1.0 - tex_mortar * 0.78, has_tex_grid);
			float ashlar_chamfer = mix(proc_ashlar_chamfer, tex_chamfer, has_tex_grid);

			float use_radial = (medallion_tier > 0.5) ? 1.0 : (1.0 - smoothstep(8.2, 10.4, r));
			float seam = mix(ashlar_seam, radial_seam, use_radial);
			float bevel = mix(ashlar_bevel, radial_bevel, use_radial);
			float chamfer = mix(ashlar_chamfer, radial_chamfer, use_radial);
			float tile_rnd = mix(ashlar_id, radial_id, use_radial);

			// Travertine porous grain & balanced mid-value stone variation
			float grain = fbm2(xz * 1.25);
			float fine = vnoise(xz * 5.8);
			float grain_dx = vnoise((xz + vec2(0.08, 0.0)) * 4.5) - vnoise((xz - vec2(0.08, 0.0)) * 4.5);
			float grain_dy = vnoise((xz + vec2(0.0, 0.08)) * 4.5) - vnoise((xz - vec2(0.0, 0.08)) * 4.5);

			vec3 base_a = stone_mid.rgb;
			vec3 base_b = stone_light.rgb;
			if (medallion_tier > 1.5) {
				// CenterRingInner: calm slightly darker slate-travertine center court so fighter silhouettes pop!
				base_a = stone_mid.rgb * 0.86;
				base_b = stone_warm.rgb * 0.94;
			} else if (medallion_tier > 0.5) {
				// CenterRingOuter: warm weathered travertine step ring
				base_a = stone_mid.rgb * 0.91;
				base_b = stone_light.rgb * 0.95;
			}

			vec3 tile_col = mix(base_a, base_b, tile_rnd * 0.62 + grain * 0.38);
			tile_col = mix(tile_col, stone_warm.rgb * 0.95, smoothstep(0.42, 0.84, grain) * 0.30);
			tile_col *= mix(0.90, 1.05, bevel);
			tile_col *= mix(0.96, 1.04, fine);

			// Blend optional generated albedo texture cleanly (outer ashlar full detail, inner radial softened to prevent brick clash)
			if (use_stone_albedo_tex > 0.5) {
				vec3 tex_col = texture(stone_albedo_tex, stone_uv).rgb;
				float tex_luma = dot(tex_col, vec3(0.299, 0.587, 0.114));
				vec3 stone_ref = mix(base_a, base_b, 0.52);
				vec3 graded_tex = clamp(mix(tex_col * 0.82, stone_ref * clamp(tex_luma * 1.95, 0.52, 1.20), 0.44), vec3(0.08), vec3(0.36));
				float tex_blend = mix(0.76, 0.18, use_radial);
				tile_col = mix(tile_col, graded_tex * mix(0.90, 1.08, tile_rnd), tex_blend);
			}

			// Subtle sunlit micro-bevel lip catch on stone slab edges
			tile_col *= (1.0 + chamfer * 0.065);

			// Weathered hairline stone cracks & porous patina (matte recessed crevices)
			float cr_n = vnoise(xz * 0.94 + vec2(19.2, -7.4));
			float cr_branch = vnoise(xz * 2.45 + vec2(-6.1, 13.8));
			float crack_primary = 1.0 - smoothstep(0.0, 0.026, abs(cr_n - 0.5));
			float crack_fine = (1.0 - smoothstep(0.0, 0.020, abs(cr_branch - 0.5))) * 0.55;
			float crack_patch = smoothstep(0.44, 0.78, vnoise(xz * 0.44 + vec2(3.1, 8.2)));
			float crack = clamp(max(crack_primary, crack_fine) * crack_patch, 0.0, 1.0);
			tile_col = mix(tile_col, mortar_color.rgb * 0.86, crack * 0.58);

			// Subtle ambient contact darkening near North Colosseum Wall
			float north_ao = smoothstep(-half_z + 2.4, -half_z + 0.35, wp.z);
			tile_col *= mix(1.0, 0.74, north_ao * (1.0 - step(0.5, medallion_tier)));

			// Apply crisp recessed mortar joints (balanced contrast so fighters pop effortlessly)
			float seam_darken = mix(0.68, 0.62, use_radial);
			vec3 col = mix(tile_col, mortar_color.rgb, seam * seam_darken);

			// 3) Ornate Gold & Aged Bronze Medallion Inlays
			float band_center = 1.0 - smoothstep(0.04, 0.11, abs(r - 1.25));
			float band_inner = 1.0 - smoothstep(0.06, 0.14, abs(r - 2.48));
			float band_mid = 1.0 - smoothstep(0.06, 0.15, abs(r - 5.05));
			float band_outer = 1.0 - smoothstep(0.07, 0.16, abs(r - 7.38));
			float band_court = 1.0 - smoothstep(0.07, 0.16, abs(r - 10.55));

			// Inner medallion sun-compass star + carved outer rune ring
			float inner_star_spoke = abs(fract(ang_norm * 8.0 + 0.5) - 0.5) * (r * 0.82);
			float spokes = (1.0 - smoothstep(0.045, 0.105, inner_star_spoke)) * smoothstep(0.75, 1.05, r) * (1.0 - smoothstep(10.2, 10.6, r));
			float diag_spoke = abs(fract(ang_norm * 16.0 + 0.5) - 0.5) * (r * 0.82);
			float minor_spokes = (1.0 - smoothstep(0.03, 0.075, diag_spoke)) * smoothstep(2.55, 2.85, r) * (1.0 - smoothstep(4.85, 5.05, r));

			// Recessed dark bronze border groove cradling gold inlays for depth
			float rune_zone_outer = smoothstep(5.40, 5.65, r) * (1.0 - smoothstep(7.00, 7.25, r));
			float rune_ticks = step(0.52, fract(ang_norm * 36.0)) * (1.0 - smoothstep(0.24, 0.38, abs(fract(r * 0.95) - 0.5)));
			float rune_glyph = rune_zone_outer * rune_ticks * step(0.30, sin(ang_norm * 6.2831853 * 18.0) * 0.5 + 0.5);

			// Center rosette emblem (r < 1.22m on CenterRingInner)
			float rosette_mask = (1.0 - smoothstep(1.10, 1.24, r)) * step(1.5, medallion_tier);
			float rosette_petal = abs(sin(ang_norm * 6.2831853 * 4.0)) * 0.35 + 0.65;
			float rosette_ring = 1.0 - smoothstep(0.05, 0.12, abs(r - 0.82 * rosette_petal));
			col = mix(col, stone_mid.rgb * 0.64, rosette_mask * 0.60);

			float bronze_band = clamp(max(band_outer * 1.15, max(minor_spokes * 0.85, rune_glyph * 0.72)), 0.0, 1.0);
			float gold_mask = clamp(max(max(band_center, band_inner), max(band_mid, max(band_court, max(spokes * 0.88, rosette_ring * rosette_mask)))), 0.0, 1.0);

			vec3 rich_bronze = bronze_inlay.rgb * mix(0.88, 1.12, fine);
			vec3 rich_gold = gold_inlay.rgb * mix(0.86, 1.10, fine);
			col = mix(col, rich_bronze, bronze_band * 0.85);
			col = mix(col, rich_gold, gold_mask);

			// 4) Ring-Out Danger Crimson-Bronze Edge Trim along open cliffs (MainFloor)
			float cliff_zone = 0.0;
			float gold_frame = 0.0;
			if (medallion_tier < 0.5) {
				float near_x = smoothstep(half_x - 1.55, half_x - 1.25, abs(wp.x));
				float near_z_south = smoothstep(half_z - 1.55, half_z - 1.25, wp.z) * (1.0 - smoothstep(7.9, 8.35, abs(wp.x)));
				cliff_zone = clamp(max(near_x, near_z_south), 0.0, 1.0);

				float edge_dist = min(half_x - abs(wp.x), (abs(wp.x) < 8.2 && wp.z > 0.0) ? (half_z - wp.z) : 99.0);
				gold_frame = (1.0 - smoothstep(0.05, 0.13, abs(edge_dist - 1.38))) + (1.0 - smoothstep(0.05, 0.13, abs(edge_dist - 0.24)));
				float chev_coord = (near_x > near_z_south) ? wp.z : wp.x;
				float chev = step(0.45, fract(chev_coord * 0.65 + edge_dist * 0.45));
				vec3 trim_col = mix(danger_crimson.rgb * 0.74, danger_crimson.rgb * 1.04, chev * 0.65);
				trim_col = mix(trim_col, gold_inlay.rgb, clamp(gold_frame, 0.0, 1.0));
				col = mix(col, trim_col, cliff_zone * 0.90);
			}

			float metal_mask = clamp(max(max(gold_mask, bronze_band * 0.75), cliff_zone * clamp(gold_frame, 0.0, 1.0)), 0.0, 1.0);
			// Tactile stone roughness contrast: smooth worn travertine & bevel lips vs dead-matte cracks & mortar
			float base_stone_rough = mix(0.60, 0.75, grain * 0.65 + fine * 0.35);
			if (use_stone_roughness_tex > 0.5) {
				float mapped_r = clamp(mix(0.54, 0.90, tex_rough_sample), 0.50, 0.94);
				base_stone_rough = mix(base_stone_rough, mapped_r, mix(0.75, 0.30, use_radial));
			}
			base_stone_rough = clamp(base_stone_rough - chamfer * 0.10, 0.48, 0.94);
			float crevice_mask = clamp(max(seam, crack * 0.92), 0.0, 1.0);
			float stone_rough = mix(base_stone_rough, 0.94, crevice_mask);

			final_albedo = col;
			final_rough = mix(stone_rough, 0.30, metal_mask);
			final_metal = mix(0.04, 0.54, metal_mask);
			// Restrained warm sheen on gold inlays (zero floor glare)
			final_emit = gold_inlay.rgb * (gold_mask * 0.010 + cliff_zone * clamp(gold_frame, 0.0, 1.0) * 0.022);

			if (use_stone_normal_tex > 0.5) {
				final_nrm = texture(stone_normal_tex, stone_uv).rgb;
				float nrm_strength = mix(0.82, 0.36, use_radial) * (1.0 - metal_mask * 0.68);
				final_nrm_depth = nrm_strength * (1.0 - crack * 0.35);
			} else {
				final_nrm = vec3(0.5 + grain_dx * 0.24, 0.5 + grain_dy * 0.24, 1.0);
				final_nrm_depth = 0.52 * (1.0 - seam * 0.45) * (1.0 - metal_mask * 0.65);
			}
		} else {
			// Carved Colosseum Retaining Wall Side Rim (and 6mm medallion chamfer rim)
			vec2 suv = vec2(wp.x + wp.z, wp.y);
			float course = fract(wp.y * 1.45);
			float block_x = fract(suv.x * 0.42 + floor(wp.y * 1.45) * 0.5);
			float seam_s = 1.0 - smoothstep(0.03, 0.08, min(min(course, 1.0 - course), min(block_x, 1.0 - block_x)));
			float cornice = smoothstep(-0.26, -0.10, wp.y);
			float gold_lip = 1.0 - smoothstep(0.03, 0.09, abs(wp.y + 0.24));
			float shade_bot = smoothstep(-1.5, 0.0, wp.y);
			vec3 side_col = mix(stone_mid.rgb * 0.62, stone_light.rgb * 0.90, shade_bot * 0.75 + cornice * 0.25);
			side_col = mix(side_col, mortar_color.rgb, seam_s * 0.78);
			side_col = mix(side_col, bronze_inlay.rgb, step(0.5, medallion_tier) * 0.85);
			side_col = mix(side_col, gold_inlay.rgb, gold_lip * 0.9);
			final_albedo = side_col;
			final_rough = mix(0.72, 0.28, max(gold_lip, step(0.5, medallion_tier) * 0.5));
			final_metal = mix(0.08, 0.55, max(gold_lip, step(0.5, medallion_tier) * 0.5));
			final_emit = gold_inlay.rgb * gold_lip * 0.05;
		}
	} else {
		// === ROOFTOP RING: Wet Dark-Slate Concrete, Yellow Hazard Perimeter & Cyan-Magenta Neon ===
		if (is_top > 0.5) {
			vec2 xz = wp.xz;
			float r = length(xz);
			float ang_norm = (atan(xz.y, xz.x) + 3.14159265) / 6.2831853;

			// Align concrete slab bevel/seam grid cleanly to bolted 4x4 panel texture (zero colliding grid!)
			float roof_grid_scale = (use_roof_albedo_tex > 0.5) ? (roof_tex_uv_scale * 4.0) : 0.52;
			vec2 guv = xz * roof_grid_scale;
			if (use_roof_albedo_tex < 0.5) {
				float row_id = floor(guv.y);
				guv.x += mod(row_id, 2.0) * 0.5;
			}
			vec2 cid = floor(guv);
			vec2 cf = fract(guv);
			float edge_min = min(min(cf.x, 1.0 - cf.x), min(cf.y, 1.0 - cf.y));
			float seam = 1.0 - smoothstep(0.018, 0.048, edge_min);
			float panel_chamfer = smoothstep(0.024, 0.058, edge_min) * (1.0 - smoothstep(0.068, 0.135, edge_min));
			float rnd = hash21(cid + vec2(3.7, 9.1));

			float wet_n = fbm2(xz * 0.25 + vec2(2.1, -3.4));
			float puddle = smoothstep(0.45, 0.66, wet_n);
			float damp = smoothstep(0.32, 0.56, wet_n);
			float grit = vnoise(xz * 4.2);

			// Subtle weathered hairline concrete stress cracks (matte recessed crevices)
			float r_cr = vnoise(xz * 1.12 + vec2(-11.4, 7.8));
			float r_crack = (1.0 - smoothstep(0.0, 0.022, abs(r_cr - 0.5))) * smoothstep(0.50, 0.80, vnoise(xz * 0.48 + vec2(5.2, -3.1))) * (1.0 - puddle * 0.85);

			vec3 tile_col = mix(roof_slate_b.rgb, roof_slate_a.rgb, rnd * 0.70 + 0.30);
			if (use_roof_albedo_tex > 0.5) {
				vec3 rtex = texture(roof_albedo_tex, xz * roof_tex_uv_scale).rgb;
				tile_col = mix(tile_col, clamp(rtex * 1.18, vec3(0.03), vec3(0.28)) * mix(0.90, 1.10, rnd), 0.74);
			}
			tile_col *= mix(0.94, 1.05, grit);
			tile_col *= (1.0 + panel_chamfer * 0.075);
			// Calm wet slate rain sheen without jarring neon cyan puddles
			tile_col = mix(tile_col, tile_col * 0.86 + vec3(0.010, 0.016, 0.028), damp * 0.38);
			tile_col = mix(tile_col, tile_col * 0.74 + vec3(0.016, 0.028, 0.048), puddle * 0.50);
			tile_col = mix(tile_col, roof_mortar.rgb, clamp(max(seam * 0.78, r_crack * 0.55), 0.0, 1.0));

			// Subtle architectural conduit lines
			float tech_line = (1.0 - smoothstep(0.018, 0.045, abs(fract(xz.x * 0.25) - 0.5)))
				+ (1.0 - smoothstep(0.018, 0.045, abs(fract(xz.y * 0.25) - 0.5)));
			tech_line = clamp(tech_line, 0.0, 1.0) * 0.10;

			float neon_mask = 0.0;
			vec3 neon_col_emit = vec3(0.0);
			float painted_mask = 0.0;

			if (medallion_tier > 0.5) {
				// HelipadDisc surface: matte weathered pad markings (zero eye-searing emission!)
				float inner_pad = 1.0 - smoothstep(4.95, 5.15, r);
				tile_col = mix(tile_col, tile_col * 0.86, inner_pad * 0.45);

				float yellow_ring = 1.0 - smoothstep(0.05, 0.13, abs(r - 5.34));
				float yellow_dash = step(0.30, fract(ang_norm * 24.0));
				float cross_ticks = (1.0 - smoothstep(0.04, 0.10, min(abs(xz.x), abs(xz.y))))
					* smoothstep(3.85, 4.05, r) * (1.0 - smoothstep(4.95, 5.10, r));
				float yellow_paint = clamp(max(yellow_ring * yellow_dash, cross_ticks), 0.0, 1.0);
				float paint_wear = mix(0.78, 0.94, grit);

				float cyan_ring = 1.0 - smoothstep(0.04, 0.11, abs(r - 5.88));
				float minor_ticks = (1.0 - smoothstep(0.025, 0.06, abs(fract(ang_norm * 32.0) - 0.5) * r * 0.18))
					* smoothstep(4.55, 4.70, r) * (1.0 - smoothstep(4.95, 5.08, r));

				tile_col = mix(tile_col, hazard_yellow.rgb * paint_wear, yellow_paint * 0.84);
				tile_col = mix(tile_col, neon_cyan.rgb, clamp(max(cyan_ring, minor_ticks * 0.58), 0.0, 1.0) * 0.80);
				painted_mask = clamp(max(yellow_paint, cyan_ring), 0.0, 1.0);
				neon_col_emit = hazard_yellow.rgb * yellow_paint * 0.035 + neon_cyan.rgb * cyan_ring * 0.10;
			} else {
				// MainFloor: calm helipad approach markers + weathered Ring-Out chevrons + muted rim trim
				float ex = half_x - abs(wp.x);
				float ez = half_z - abs(wp.z);
				float ed = min(ex, ez);
				float corner_zone = smoothstep(3.4, 1.4, max(ex, ez));

				// Outer helipad approach brackets (r = 6.45 .. 7.45 along cardinal axes)
				float app_axis = 1.0 - smoothstep(0.08, 0.18, min(abs(xz.x), abs(xz.y)));
				float app_band = smoothstep(6.35, 6.50, r) * (1.0 - smoothstep(7.35, 7.50, r));
				float app_ring = (1.0 - smoothstep(0.035, 0.09, abs(r - 6.95))) * step(0.45, fract(ang_norm * 16.0));
				float approach_yellow = clamp(max(app_axis * app_band, app_ring * 0.65), 0.0, 1.0);
				tile_col = mix(tile_col, hazard_yellow.rgb * 0.82, approach_yellow * 0.72);

				// Ring-Out Caution Safety Chevron Band (ed = 0.28 .. 0.84)
				float safety_band = smoothstep(0.24, 0.30, ed) * (1.0 - smoothstep(0.80, 0.86, ed));
				float chev = step(0.46, fract((abs(wp.x) + abs(wp.z)) * 0.72));
				vec3 hazard_paint = mix(vec3(0.06, 0.065, 0.09), hazard_yellow.rgb * mix(0.78, 0.94, grit), chev);
				tile_col = mix(tile_col, hazard_paint, safety_band * 0.86);

				// Crisp outer Rim Bar (ed ~ 0.14) + subtle inner tactical boundary line (ed ~ 1.16)
				float outer_strip = 1.0 - smoothstep(0.04, 0.12, abs(ed - 0.14));
				float inner_strip = (1.0 - smoothstep(0.035, 0.095, abs(ed - 1.16))) * step(0.32, fract((wp.x + wp.z) * 0.55));
				float pulse = 0.92 + 0.08 * sin(TIME * 2.0 + (wp.x - wp.z) * 0.30);

				vec3 outer_neon_col = mix(neon_cyan.rgb, neon_magenta.rgb, corner_zone);
				vec3 inner_neon_col = mix(neon_magenta.rgb, neon_cyan.rgb, step(0.5, fract((abs(wp.x) + abs(wp.z)) * 0.25)));
				neon_mask = clamp(max(outer_strip, inner_strip * 0.85), 0.0, 1.0);
				tile_col = mix(tile_col, outer_neon_col, outer_strip * 0.84);
				tile_col = mix(tile_col, inner_neon_col, inner_strip * 0.70);

				// Subtle twilight puddle reflection near perimeter
				float edge_glow_falloff = 1.0 - smoothstep(0.2, 4.4, ed);
				float puddle_shimmer = puddle * (0.25 + 0.55 * edge_glow_falloff) * (0.65 + 0.35 * sin(xz.x * 1.5 - xz.y * 0.9 + TIME * 0.8));
				vec3 refl_tint = mix(neon_cyan.rgb, neon_magenta.rgb, 0.40 + 0.40 * sin(xz.x * 0.35 + xz.y * 0.25));

				painted_mask = clamp(max(safety_band, approach_yellow), 0.0, 1.0);
				neon_col_emit = outer_neon_col * outer_strip * 0.24 * pulse
					+ inner_neon_col * inner_strip * 0.15 * pulse
					+ neon_cyan.rgb * tech_line * 0.04
					+ hazard_yellow.rgb * safety_band * chev * 0.02
					+ refl_tint * puddle_shimmer * 0.035;
			}

			// Dry concrete & cracked seams = matte (0.72..0.92), chamfer & damp = satin (0.44..0.54), rain puddles = glossy (0.15)
			float dry_rough = clamp(mix(0.66, 0.78, grit) - panel_chamfer * 0.10 - damp * 0.16, 0.42, 0.86);
			float r_crevice = clamp(max(seam * 0.90, r_crack * 0.95), 0.0, 1.0);
			dry_rough = mix(dry_rough, 0.92, r_crevice);
			final_albedo = tile_col;
			final_rough = mix(mix(dry_rough, 0.42, painted_mask), 0.15, puddle * (1.0 - neon_mask) * (1.0 - r_crevice * 0.5));
			final_metal = mix(0.14, 0.42, puddle);
			final_emit = neon_col_emit;

			if (use_roof_normal_tex > 0.5) {
				final_nrm = texture(roof_normal_tex, xz * roof_tex_uv_scale).rgb;
				final_nrm_depth = mix(0.86, 0.14, puddle);
			}
		} else {
			// Rooftop Slab Vertical Retaining Edge: Concrete Panels + Caution Lip + Muted Teal/Rose Trim
			float rib = step(0.5, fract((wp.x + wp.z) * 0.65));
			float panel_seam = 1.0 - smoothstep(0.02, 0.06, abs(fract((wp.x + wp.z) * 0.35) - 0.5));
			float top_caution = (1.0 - smoothstep(0.02, 0.07, abs(wp.y + 0.07))) * step(0.45, fract((wp.x + wp.z) * 0.85));
			float strip_cyan = 1.0 - smoothstep(0.035, 0.09, abs(wp.y + 0.23));
			float strip_mag = 1.0 - smoothstep(0.03, 0.08, abs(wp.y + 0.64));

			vec3 side_col = mix(roof_slate_b.rgb * 0.82, roof_slate_a.rgb * 1.04, rib * 0.45);
			side_col = mix(side_col, roof_mortar.rgb, panel_seam * 0.75);
			side_col = mix(side_col, hazard_yellow.rgb * 0.82, top_caution * 0.82);
			side_col = mix(side_col, neon_cyan.rgb, strip_cyan * 0.84);
			side_col = mix(side_col, neon_magenta.rgb, strip_mag * 0.80);

			final_albedo = side_col;
			final_rough = 0.48;
			final_metal = 0.36;
			final_emit = neon_cyan.rgb * strip_cyan * 0.22 + neon_magenta.rgb * strip_mag * 0.16 + hazard_yellow.rgb * top_caution * 0.03;
		}
	}

	ALBEDO = final_albedo;
	ROUGHNESS = final_rough;
	METALLIC = final_metal;
	NORMAL_MAP = final_nrm;
	NORMAL_MAP_DEPTH = final_nrm_depth;
	EMISSION = final_emit;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float shadow_cut = smoothstep(0.18, 0.52, ATTENUATION);
	float band_lit = smoothstep(-0.08, 0.05, ndl) * shadow_cut;
	float band_key = smoothstep(0.40, 0.54, ndl) * shadow_cut;

	// Balanced mid-value cel curve so rooftop shadows stay readable slate-indigo instead of pitch black
	float shadow_floor = (stage_mode < 0.5) ? 0.42 : 0.48;
	float cel = mix(shadow_floor, 0.80, band_lit);
	cel = mix(cel, 0.90, band_key);

	// Cool azure-indigo sky shadows vs warm sunlit key
	vec3 shadow_tint = (stage_mode < 0.5) ? vec3(0.58, 0.64, 0.82) : vec3(0.58, 0.60, 0.78);
	vec3 key_col = (stage_mode < 0.5) ? vec3(0.95, 0.92, 0.87) : vec3(0.96, 0.88, 0.79);
	vec3 lit_tint = mix(shadow_tint, key_col, band_lit);
	DIFFUSE_LIGHT += (LIGHT_COLOR / PI) * cel * lit_tint;

	// Tactile stone micro-bevel satin sheen (suppressed to 0 in cracks/mortar where ROUGHNESS >= 0.88)
	// + crisp specular highlight on inlaid bronze/gold and wet rooftop rain puddles
	vec3 half_vec = normalize(LIGHT + VIEW);
	float ndh = max(dot(NORMAL, half_vec), 0.0);
	float wet_or_metal = smoothstep(0.46, 0.14, ROUGHNESS);
	float stone_satin = smoothstep(0.88, 0.50, ROUGHNESS) * (1.0 - wet_or_metal);
	float stone_spec = smoothstep(0.62, 0.90, ndh) * band_lit * shadow_cut * stone_satin;
	vec3 stone_spec_tint = (stage_mode < 0.5) ? vec3(0.96, 0.91, 0.82) : vec3(0.62, 0.70, 0.82);
	SPECULAR_LIGHT += stone_spec_tint * (LIGHT_COLOR / PI) * stone_spec * ((stage_mode < 0.5) ? 0.068 : 0.055);

	float spec_band = smoothstep(0.83, 0.92, ndh) * band_lit * shadow_cut * wet_or_metal;
	vec3 spec_tint = (stage_mode < 0.5) ? gold_inlay.rgb : vec3(0.48, 0.68, 0.80);
	SPECULAR_LIGHT += spec_tint * (LIGHT_COLOR / PI) * spec_band * ((stage_mode < 0.5) ? 0.20 : 0.24);
}
