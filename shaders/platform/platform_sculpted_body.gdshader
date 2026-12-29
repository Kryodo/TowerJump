shader_type canvas_item;

instance uniform float platform_width = 220.0;
instance uniform float landing_pulse: hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 uv = UV;
	float x = clamp(uv.x, 0.0, 1.0);
	float y = clamp(uv.y, 0.0, 1.0);

	// Deep violet shell. The upper return catches light; the lower half falls
	// quickly into a near-black underside so the object has real visual depth.
	vec3 crown = vec3(0.155, 0.092, 0.235);
	vec3 upper_side = vec3(0.082, 0.047, 0.135);
	vec3 lower_side = vec3(0.031, 0.020, 0.058);
	vec3 underside = vec3(0.012, 0.008, 0.023);
	vec3 body = mix(crown, upper_side, smoothstep(0.04, 0.34, y));
	body = mix(body, lower_side, smoothstep(0.30, 0.76, y));
	body = mix(body, underside, smoothstep(0.72, 1.0, y));

	// A narrow bevel highlight defines the upper shell edge instead of bathing
	// the entire body in a soft, washed-out violet.
	float upper_bevel = exp(-pow((y - 0.035) / 0.045, 2.0));
	body += vec3(0.19, 0.115, 0.29) * upper_bevel * 0.42;

	// Flat end facets and the lower roll give the silhouette harder structure.
	float side_edge = min(x, 1.0 - x);
	float end_facet = 1.0 - smoothstep(0.0, 0.085, side_edge);
	body *= 1.0 - end_facet * 0.34;
	float lower_roll = smoothstep(0.84, 1.0, y);
	body *= 1.0 - lower_roll * 0.30;

	// Controlled landing reflection on the body shell.
	float landing = exp(-pow((y - 0.76) / 0.19, 2.0))
		* smoothstep(0.0, 0.08, landing_pulse);
	body += vec3(0.075, 0.105, 0.24) * landing;

	COLOR = vec4(body, 1.0);
}
