shader_type canvas_item;

varying vec4 tint;

void vertex() {
	tint = COLOR;
}

float white_ink(vec4 sample_color) {
	return smoothstep(0.55, 0.92, sample_color.r) * smoothstep(0.48, 0.95, sample_color.a);
}

void fragment() {
	vec4 base = texture(TEXTURE, UV);
	float white = 0.0;
	for (int index = 0; index < 8; index++) {
		float angle = float(index) * TAU / 8.0;
		vec2 offset = vec2(cos(angle), sin(angle)) * TEXTURE_PIXEL_SIZE * 12.0;
		white = max(white, white_ink(texture(TEXTURE, UV + offset)));
	}
	float alpha = max(base.a, white);
	vec3 ink = max(base.rgb * base.a, vec3(white)) / max(alpha, 0.001);
	COLOR = vec4(ink, alpha) * tint;
}
