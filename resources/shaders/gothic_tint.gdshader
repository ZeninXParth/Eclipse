shader_type canvas_item;

uniform vec4 tint_color : source_color = vec4(0.32, 0.36, 0.52, 1.0);
uniform float desaturate : hint_range(0.0, 1.0) = 0.72;
uniform float brightness : hint_range(0.1, 2.0) = 0.58;
uniform float contrast : hint_range(0.5, 2.0) = 1.15;

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	float luma = dot(tex.rgb, vec3(0.299, 0.587, 0.114));
	vec3 gray = vec3(luma);
	vec3 mixed = mix(tex.rgb, gray, desaturate);
	vec3 contrasted = (mixed - 0.5) * contrast + 0.5;
	vec3 final_rgb = clamp(contrasted * brightness * tint_color.rgb * 2.0, 0.0, 1.0);
	COLOR = vec4(final_rgb, tex.a * COLOR.a * tint_color.a);
}
