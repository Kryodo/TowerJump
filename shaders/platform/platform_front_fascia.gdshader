shader_type canvas_item;
render_mode unshaded;

instance uniform float charge_signal = 0.0;
instance uniform float energy_phase = 0.0;

void fragment() {
	vec2 uv = UV;
	float x = clamp(uv.x, 0.0, 1.0);
	float y = clamp(uv.y, 0.0, 1.0);
	float charge = clamp(charge_signal, 0.0, 1.0);
	float phase = TIME * 0.24 + energy_phase;

	vec3 idle_top = vec3(0.09, 0.022, 0.22);
	vec3 idle_bottom = vec3(0.014, 0.004, 0.052);
	vec3 active_top = vec3(0.012, 0.11, 0.28);
	vec3 active_bottom = vec3(0.003, 0.025, 0.085);
	vec3 top_color = mix(idle_top, active_top, charge);
	vec3 bottom_color = mix(idle_bottom, active_bottom, charge);
	vec3 color = mix(top_color, bottom_color, smoothstep(0.0, 1.0, y));

	float side_shade = 1.0 - smoothstep(0.0, 0.13, min(x, 1.0 - x));
	color *= 1.0 - side_shade * 0.22;

	// A soft light roll along the upper fascia makes the front depth feel
	// continuous with the glossy deck instead of a separate hard attachment.
	float upper_roll = exp(-pow((y - (0.12 + 0.018 * sin(x * 3.8 - phase))) / 0.10, 2.0));
	vec3 roll_color = mix(vec3(0.48, 0.18, 0.92), vec3(0.08, 0.66, 1.25), charge);
	color += roll_color * upper_roll * 0.12;

	// The lowest portion melts into the existing resonance aura.
	float bottom_fade = 1.0 - smoothstep(0.82, 1.0, y);
	COLOR = vec4(color, bottom_fade * 0.92);
}
