shader_type canvas_item;

uniform int cut = 0;

void fragment() {
	vec2 p = UV / TEXTURE_PIXEL_SIZE;
	// Lift the original brass blank from its paper tag.
	if (p.x > 560.0 && p.y > 667.0 && p.y < 1090.0) {
		discard;
	}
	if (p.x > 548.0 && p.y > 1185.0) {
		if (cut == 1 && p.y < 1264.0 && p.x > 568.0) {
			discard;
		}
		if (cut == 2 && p.y > 1294.0 && p.x > 565.0) {
			discard;
		}
	}
}
