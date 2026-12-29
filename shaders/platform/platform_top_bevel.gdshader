shader_type canvas_item;

void fragment() {
	float y = clamp(UV.y, 0.0, 1.0);
	float x = clamp(UV.x, 0.0, 1.0);

	// A feathered upper bevel is a light transition in the same material.
	// Its lower edge fades out smoothly instead of reading as a separate plate.
	float bevel_light = exp(-pow((y - 0.24) / 0.34, 2.0));
	float upper_glint = exp(-pow((y - 0.12) / 0.16, 2.0));
	float side_falloff = 0.84 + 0.16 * sin(x * 3.14159);
	vec3 violet_reflection = vec3(0.34, 0.20, 0.52) * bevel_light;
	violet_reflection += vec3(0.24, 0.17, 0.38) * upper_glint;
	float highlight_alpha = clamp(bevel_light * 0.22 + upper_glint * 0.14, 0.0, 0.32);
	COLOR = vec4(violet_reflection * side_falloff, highlight_alpha);
}
