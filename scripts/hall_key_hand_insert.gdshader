// Soften the back of the cropped sleeve as it passes out of the close shot.
shader_type canvas_item;

void fragment() {
	vec2 art = UV / TEXTURE_PIXEL_SIZE;
	COLOR.a *= smoothstep(298.0, 321.0, art.x)
		* (1.0 - smoothstep(351.0, 371.0, art.y));
}
