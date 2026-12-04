shader_type canvas_item;

float segment_distance(vec2 p, vec2 a, vec2 b) {
	vec2 travel = b - a;
	return length(p - a - travel * clamp(dot(p - a, travel) / dot(travel, travel), 0.0, 1.0));
}

void fragment() {
	vec2 p = UV / TEXTURE_PIXEL_SIZE;
	vec4 paint = texture(TEXTURE, UV);
	// The original rod and bob are replaced by the transparent pendulum layer.
	vec2 panel = smoothstep(vec2(209.0, 550.0), vec2(220.0, 562.0), p)
		* (1.0 - smoothstep(vec2(335.0, 933.0), vec2(347.0, 952.0), p));
	vec3 cavity = mix(vec3(0.055, 0.059, 0.103), vec3(0.083, 0.078, 0.139), (p.x - 234.0) / 96.0);
	paint.rgb = mix(paint.rgb, cavity, panel.x * panel.y);
	// Mask only the painted brass. A feathered edge retains the surrounding wall.
	float arm = min(segment_distance(p, vec2(413, 489), vec2(487, 487)),
		min(segment_distance(p, vec2(487, 487), vec2(488, 399)),
			segment_distance(p, vec2(488, 399), vec2(552, 399))));
	float plate = length((p - vec2(413, 488)) / vec2(1.0, 1.9)) - 10.0;
	float erase = 1.0 - smoothstep(19.0, 24.0, min(arm, plate));
	vec3 wall = texture(TEXTURE, vec2(p.x, 650.0) * TEXTURE_PIXEL_SIZE).rgb;
	// Reuse the opposite column under the old handle, including its gold cap.
	vec3 column = texture(TEXTURE, vec2(556.0 - p.x, p.y) * TEXTURE_PIXEL_SIZE).rgb;
	wall = mix(column, wall, smoothstep(423.0, 450.0, p.x));
	paint.rgb = mix(paint.rgb, wall, erase);
	float edge = smoothstep(0.0, 26.0, p.x) * (1.0 - smoothstep(561.0, 599.0, p.x));
	COLOR = vec4(paint.rgb, paint.a * COLOR.a * edge);
}
