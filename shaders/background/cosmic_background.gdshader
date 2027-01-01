shader_type canvas_item;
render_mode unshaded;

// A slow, restrained cosmic sky: deep navy-to-plum gradient, two distant
// spiral galaxies, soft nebula dust, and delicate constellation geometry.
// Everything is procedural and remains behind the gameplay scene.

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float noise2(vec2 p) {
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
	float value = noise2(p) * 0.52;
	p *= 2.03;
	value += noise2(p) * 0.28;
	p *= 2.01;
	value += noise2(p) * 0.14;
	p *= 2.02;
	value += noise2(p) * 0.06;
	return value;
}

float segment_glow(vec2 uv, vec2 a, vec2 b, float aspect, float width) {
	vec2 p = uv * vec2(aspect, 1.0);
	vec2 start = a * vec2(aspect, 1.0);
	vec2 finish = b * vec2(aspect, 1.0);
	vec2 segment = finish - start;
	float segment_length_sq = max(dot(segment, segment), 0.000001);
	float along = clamp(dot(p - start, segment) / segment_length_sq, 0.0, 1.0);
	float distance_to_line = length(p - (start + segment * along));
	return exp(-pow(distance_to_line / width, 2.0));
}

float constellation_node(vec2 uv, vec2 point, float aspect) {
	vec2 delta = (uv - point) * vec2(aspect, 1.0);
	float distance_sq = dot(delta, delta);
	float pinpoint = exp(-distance_sq / 0.0000035);
	float halo = exp(-distance_sq / 0.000075);
	return pinpoint * 0.72 + halo * 0.28;
}

// Returns a soft spiral-arm field and a concentrated galactic core.
vec2 galaxy_field(vec2 uv, vec2 center, float aspect, float radius_scale, float phase) {
	vec2 local = (uv - center) * vec2(aspect, 1.0) / radius_scale;
	float radius = length(local);
	float angle = atan(local.y, local.x);

	float spiral_phase = angle * 2.0 - radius * 6.4 + phase + TIME * 0.018;
	float arms = pow(max(0.0, 0.5 + 0.5 * cos(spiral_phase)), 3.6);
	float edge_fade = 1.0 - smoothstep(1.0, 1.72, radius);
	float radial_fade = exp(-radius * 1.8);
	float dust = 0.68 + 0.32 * fbm2(local * 8.5 + vec2(TIME * 0.006, -TIME * 0.004));
	float arm_field = (0.12 + arms * 0.88) * edge_fade * radial_fade * dust;
	float diffuse_halo = exp(-radius * radius * 1.35) * edge_fade;
	float core = exp(-radius * radius * 42.0);
	return vec2(arm_field + diffuse_halo * 0.12, core);
}

void fragment() {
	vec2 uv = UV;
	float aspect = SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;
	vec2 sky_position = uv * vec2(aspect, 1.0);

	// Keep the familiar deep navy at the top, then let indigo and muted plum
	// gently emerge lower in the scene instead of switching to a flat color.
	vec3 navy = vec3(0.0078, 0.0200, 0.0480);
	vec3 indigo = vec3(0.0130, 0.0130, 0.0520);
	vec3 plum = vec3(0.0270, 0.0105, 0.0450);
	vec3 color = mix(navy, indigo, smoothstep(0.02, 0.68, uv.y));
	color = mix(color, plum, smoothstep(0.56, 1.0, uv.y) * 0.68);

	float broad_lavender_haze = exp(
		-pow((uv.x - 0.52) / 0.62, 2.0)
		-pow((uv.y - 0.53) / 0.52, 2.0)
	);
	color += vec3(0.0060, 0.0025, 0.0180) * broad_lavender_haze;

	// Wispy nebula texture stays diffuse and low contrast, leaving platforms,
	// pickups and the player as the brightest points of interest.
	vec2 cloud_motion = vec2(TIME * 0.0035, -TIME * 0.0022);
	float cloud_noise = fbm2(sky_position * vec2(15.0, 8.0) + cloud_motion);
	float cloud_detail = fbm2(sky_position * vec2(28.0, 15.0) - cloud_motion * 0.7);
	float cloud_mask = smoothstep(0.30, 0.70, cloud_noise * 0.72 + cloud_detail * 0.28);
	float cloud_region_a = exp(
		-pow((uv.x - 0.46) / 0.54, 2.0)
		-pow((uv.y - 0.34) / 0.25, 2.0)
	);
	float cloud_region_b = exp(
		-pow((uv.x - 0.58) / 0.52, 2.0)
		-pow((uv.y - 0.76) / 0.23, 2.0)
	);
	color += vec3(0.021, 0.007, 0.043) * cloud_mask * cloud_region_a * 0.52;
	color += vec3(0.012, 0.009, 0.044) * cloud_mask * cloud_region_b * 0.46;

	// Two distant spiral galaxies, deliberately understated rather than
	// photographic: soft blue-violet arms with only a tiny warm-lavender core.
	vec2 galaxy_upper = galaxy_field(uv, vec2(0.75, 0.145), aspect, 0.145, 0.8);
	vec2 galaxy_lower = galaxy_field(uv, vec2(0.28, 0.845), aspect, 0.118, 2.1);
	color += vec3(0.050, 0.034, 0.112) * galaxy_upper.x;
	color += vec3(0.074, 0.028, 0.095) * galaxy_lower.x;
	color += vec3(0.135, 0.112, 0.225) * galaxy_upper.y * 0.52;
	color += vec3(0.145, 0.092, 0.205) * galaxy_lower.y * 0.48;

	// Fine star field. Cell spacing is aspect-correct so stars remain round
	// on portrait and landscape screens; only a small fraction of cells glow.
	vec2 star_grid = sky_position * 76.0;
	vec2 star_cell = floor(star_grid);
	vec2 star_local = fract(star_grid);
	float star_seed = hash21(star_cell + vec2(19.2, 7.4));
	vec2 star_jitter = vec2(
		hash21(star_cell + vec2(11.0, 31.0)),
		hash21(star_cell + vec2(47.0, 5.0))
	) * 0.66 + 0.17;
	vec2 star_delta = star_local - star_jitter;
	float star_size = mix(0.035, 0.085, hash21(star_cell + vec2(3.0, 61.0)));
	float star_core = exp(-dot(star_delta, star_delta) / (star_size * star_size));
	float star_halo = exp(-dot(star_delta, star_delta) / (star_size * star_size * 13.0));
	float star_presence = smoothstep(0.986, 0.998, star_seed);
	float twinkle = 0.76 + 0.24 * sin(
		TIME * mix(0.7, 2.0, star_seed) + star_seed * 6.28318
	);
	vec3 star_tint = mix(
		vec3(0.44, 0.66, 1.02),
		vec3(0.94, 0.66, 1.18),
		hash21(star_cell + vec2(23.0, 17.0))
	);
	color += star_tint * star_presence * twinkle * (star_core * 0.48 + star_halo * 0.11);

	// Two thin, low-opacity constellations. Their small nodes are a touch
	// brighter than the connecting threads, like distant plotted star maps.
	vec2 a0 = vec2(0.12, 0.275);
	vec2 a1 = vec2(0.205, 0.225);
	vec2 a2 = vec2(0.292, 0.285);
	vec2 a3 = vec2(0.374, 0.190);
	vec2 a4 = vec2(0.455, 0.225);
	float constellation_a = 0.0;
	constellation_a += segment_glow(uv, a0, a1, aspect, 0.00125);
	constellation_a += segment_glow(uv, a1, a2, aspect, 0.00125);
	constellation_a += segment_glow(uv, a2, a3, aspect, 0.00125);
	constellation_a += segment_glow(uv, a3, a4, aspect, 0.00125);

	vec2 b0 = vec2(0.535, 0.505);
	vec2 b1 = vec2(0.625, 0.458);
	vec2 b2 = vec2(0.705, 0.535);
	vec2 b3 = vec2(0.790, 0.482);
	vec2 b4 = vec2(0.875, 0.565);
	float constellation_b = 0.0;
	constellation_b += segment_glow(uv, b0, b1, aspect, 0.00115);
	constellation_b += segment_glow(uv, b1, b2, aspect, 0.00115);
	constellation_b += segment_glow(uv, b2, b3, aspect, 0.00115);
	constellation_b += segment_glow(uv, b3, b4, aspect, 0.00115);

	color += vec3(0.095, 0.16, 0.32) * constellation_a * 0.105;
	color += vec3(0.10, 0.15, 0.30) * constellation_b * 0.095;

	float constellation_nodes = 0.0;
	constellation_nodes += constellation_node(uv, a0, aspect);
	constellation_nodes += constellation_node(uv, a1, aspect);
	constellation_nodes += constellation_node(uv, a2, aspect);
	constellation_nodes += constellation_node(uv, a3, aspect);
	constellation_nodes += constellation_node(uv, a4, aspect);
	constellation_nodes += constellation_node(uv, b0, aspect);
	constellation_nodes += constellation_node(uv, b1, aspect);
	constellation_nodes += constellation_node(uv, b2, aspect);
	constellation_nodes += constellation_node(uv, b3, aspect);
	constellation_nodes += constellation_node(uv, b4, aspect);
	color += vec3(0.34, 0.44, 0.72) * constellation_nodes * 0.30;

	COLOR = vec4(color, 1.0);
}
