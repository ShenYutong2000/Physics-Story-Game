// Use the empty third hook and plain boards from the painted rack.
shader_type canvas_item;

uniform bool close_shot = false;
uniform vec2 hook_row;
varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	vec2 p = UV / TEXTURE_PIXEL_SIZE;
	if (close_shot) {
		if (p.x < 64.0) {
			p.x = mix(0.5, 64.0, clamp((p.x + 115.0) / 179.0, 0.0, 1.0));
		} else if (p.x > 831.0) {
			float distance = p.x - 831.0;
			p.x = 831.0 + 55.0 * distance / (distance + 55.0);
		}
		p.y = min(p.y, 886.0);
	}
	vec2 painted_uv = p * TEXTURE_PIXEL_SIZE;
	if (p.x > 113.0 && p.x < 768.0 && p.y > 295.0 && p.y < 650.0) {
		float first_hook = hook_row.x;
		float spacing = hook_row.y;
		float column = clamp(floor((p.x - first_hook) / spacing + 0.5), 0.0, 2.0);
		float dx = p.x - (first_hook + column * spacing);
		// Blend the edges of each painted hook over the unobstructed grain.
		float hook = (1.0 - smoothstep(45.0, 56.0, abs(dx)))
			* smoothstep(300.0, 310.0, p.y) * (1.0 - smoothstep(444.0, 475.0, p.y));
		float grain_x = 584.0 + abs(mod(p.x - 113.0, 76.0) - 38.0);
		vec4 grain = texture(TEXTURE, vec2(grain_x, p.y) * TEXTURE_PIXEL_SIZE);
		vec4 brass = texture(TEXTURE, vec2(538.0 + dx, p.y) * TEXTURE_PIXEL_SIZE);
		vec4 original = texture(TEXTURE, painted_uv);
		float edge = smoothstep(295.0, 304.0, p.y) * (1.0 - smoothstep(641.0, 650.0, p.y))
			* smoothstep(113.0, 121.0, p.x) * (1.0 - smoothstep(756.0, 768.0, p.x));
		COLOR = tint * mix(original, mix(grain, brass, hook), edge);
	} else {
		COLOR = tint * texture(TEXTURE, painted_uv);
	}
}
