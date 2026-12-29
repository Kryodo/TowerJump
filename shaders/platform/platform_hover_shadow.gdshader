shader_type canvas_item;

uniform vec4 shadow_color : source_color = vec4(0.18, 0.07, 0.42, 0.20);
uniform float softness : hint_range(0.4, 4.0) = 1.8;

void fragment() {
	vec2 centered = (UV - vec2(0.5)) * 2.0;
	float distance_from_center = length(vec2(centered.x, centered.y * 1.28));
	float falloff = 1.0 - smoothstep(0.12, 1.0, distance_from_center);
	float alpha = pow(max(falloff, 0.0), softness);
	COLOR = vec4(shadow_color.rgb, shadow_color.a * alpha);
}
