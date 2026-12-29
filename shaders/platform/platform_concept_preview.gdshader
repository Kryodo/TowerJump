shader_type canvas_item;

instance uniform float style_id = 0.0;
instance uniform float approach_charge = 0.0;
instance uniform float activated = 0.0;
instance uniform float landing_confirm = 0.0;

void fragment() {
	vec2 uv = UV;
	float x = clamp(uv.x, 0.0, 1.0);
	float y = clamp(uv.y, 0.0, 1.0);
	float style = floor(style_id + 0.5);

	vec3 top_color;
	vec3 mid_color;
	vec3 lower_color;

	if (style < 0.5) {
		top_color = vec3(0.34, 0.22, 0.53);
		mid_color = vec3(0.24, 0.14, 0.40);
		lower_color = vec3(0.105, 0.060, 0.19);
	} else if (style < 1.5) {
		top_color = vec3(0.40, 0.25, 0.61);
		mid_color = vec3(0.29, 0.17, 0.47);
		lower_color = vec3(0.12, 0.072, 0.23);
	} else {
		top_color = vec3(0.30, 0.19, 0.49);
		mid_color = vec3(0.22, 0.13, 0.38);
		lower_color = vec3(0.095, 0.055, 0.18);
	}

	vec3 surface = mix(top_color, mid_color, smoothstep(0.10, 0.64, y));
	surface = mix(surface, lower_color, smoothstep(0.66, 1.0, y));

	// Soft molded volume in the same surface.
	float upper_roll = exp(-pow((y - 0.12) / 0.16, 2.0));
	float lower_roll = smoothstep(0.68, 1.0, y);
	float side_roll = 1.0 - smoothstep(0.78, 1.0, abs(x - 0.5));
	surface += vec3(0.13, 0.085, 0.20) * upper_roll * 0.32;
	surface *= 1.0 - lower_roll * 0.17;
	surface *= 0.90 + side_roll * 0.10;

	if (style < 0.5) {
		float broad_gloss = exp(
			-pow((x - 0.34) / 0.44, 2.0)
			-pow((y - 0.27) / 0.24, 2.0)
		);
		float soft_sweep = exp(
			-pow((y - (0.12 + x * 0.075)) / 0.075, 2.0)
		) * smoothstep(0.02, 0.16, x)
		  * (1.0 - smoothstep(0.77, 0.96, x));
		surface += vec3(0.25, 0.18, 0.37) * broad_gloss * 0.72;
		surface += vec3(0.31, 0.24, 0.45) * soft_sweep * 0.44;
	} else if (style < 1.5) {
		float central_gloss = exp(
			-pow((x - 0.48) / 0.36, 2.0)
			-pow((y - 0.34) / 0.30, 2.0)
		);
		float upper_glint = exp(-pow((y - 0.13) / 0.075, 2.0));
		surface += vec3(0.30, 0.23, 0.43) * central_gloss * 0.78;
		surface += vec3(0.22, 0.16, 0.34) * upper_glint * 0.28;
	} else {
		float plane_a = smoothstep(0.32, 0.48, y + x * 0.12);
		float plane_b = smoothstep(0.48, 0.64, y - x * 0.10 + 0.10);
		surface += vec3(0.075, 0.045, 0.12) * plane_a * 0.38;
		surface -= vec3(0.025, 0.012, 0.045) * plane_b;
		float face_gloss = exp(
			-pow((x - 0.30) / 0.40, 2.0)
			-pow((y - 0.22) / 0.20, 2.0)
		);
		surface += vec3(0.20, 0.15, 0.32) * face_gloss * 0.48;
	}

	// The separate, original edge shader drives the crisp neon seam.
	// Its violet/cyan state also produces restrained reflected light here.
	float charge = clamp(approach_charge, 0.0, 1.0);
	float active = clamp(activated, 0.0, 1.0);
	float confirm = clamp(landing_confirm, 0.0, 1.0);
	vec3 violet_spill = vec3(0.22, 0.08, 0.55);
	vec3 cyan_spill = vec3(0.035, 0.35, 0.60);
	vec3 spill_color = mix(violet_spill, cyan_spill,
		clamp(charge * 0.72 + active * 0.88, 0.0, 1.0));
	spill_color = mix(spill_color, vec3(0.8, 0.9, 1.0), confirm);
	float edge_spill = exp(-pow((y - 0.17) / 0.18, 2.0));
	surface += spill_color * edge_spill *
		(0.24 + charge * 0.13 + active * 0.13 + confirm * 0.16);

	COLOR = vec4(surface, 1.0);
}
