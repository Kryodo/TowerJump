shader_type canvas_item;

void fragment() {
	vec2 uv = UV;

	// Sunlit blue-violet sky shifting into a warm pink horizon.
	vec3 top_color = vec3(0.16, 0.43, 0.78);
	vec3 middle_color = vec3(0.43, 0.40, 0.82);
	vec3 lower_color = vec3(0.82, 0.48, 0.67);
	float upper_blend = smoothstep(0.02, 0.70, uv.y);
	vec3 color = mix(top_color, middle_color, upper_blend);
	color = mix(color, lower_color, smoothstep(0.48, 1.0, uv.y));

	// Broad, feathered light pools create atmosphere without literal clouds
	// or decorative objects competing with the platforms.
	float cool_glow = exp(-length((uv - vec2(0.82, 0.28)) * vec2(1.0, 1.35)) * 3.2);
	float warm_glow = exp(-length((uv - vec2(0.14, 0.82)) * vec2(1.15, 0.95)) * 3.0);
	float horizon_haze = exp(-pow((uv.y - 0.66) / 0.28, 2.0));

	color += vec3(0.08, 0.15, 0.19) * cool_glow;
	color += vec3(0.16, 0.075, 0.075) * warm_glow;
	color += vec3(0.075, 0.065, 0.12) * horizon_haze;

	// A gentle edge falloff preserves a readable center for active gameplay.
	float edge_distance = length((uv - vec2(0.5)) * vec2(0.90, 0.78));
	float edge_falloff = smoothstep(0.40, 0.95, edge_distance);
	color *= 1.0 - edge_falloff * 0.075;

	COLOR = vec4(color, 1.0);
}
