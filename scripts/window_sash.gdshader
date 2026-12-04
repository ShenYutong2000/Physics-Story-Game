shader_type canvas_item;

uniform float closure = 0.0;
uniform vec3 traces[4];

// Sheet coordinates of the four panes. The timber stays dry.
vec2 pane_edges(float x) {
	return x < 270.0 ? vec2(154., 263.) : x < 385.0 ? vec2(281., 349.) :
		x < 494.0 ? vec2(420., 485.) : vec2(502., 612.);
}

float grain_at(vec2 p) {
	vec3 v = fract(vec3(p.xyx) * 0.1031);
	v += dot(v, v.yzx + 33.33);
	return fract((v.x + v.y) * v.z);
}

float soft_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(vec2(0.), vec2(1.), fract(p));
	return mix(mix(grain_at(i), grain_at(i + vec2(1., 0.)), f.x),
		mix(grain_at(i + vec2(0., 1.)), grain_at(i + vec2(1.)), f.x), f.y);
}

// Small stationary beads catch the sky along their lower edge.
float beads(vec2 p) {
	vec2 cell = floor(p / 9.0);
	float seed = grain_at(cell);
	vec2 center = 2.0 + 5.0 * vec2(grain_at(cell + 7.2), grain_at(cell - 2.3));
	vec2 v = mod(p, 9.0) - center;
	v.y *= 0.77;
	float r = mix(0.34, 1.27, pow(grain_at(cell + 4.7), 2.0));
	float bead = 1.0 - smoothstep(r - 0.38, r + 0.38, length(v));
	return step(0.65, seed) * bead * mix(-0.18, 0.36, smoothstep(-0.4, 0.6, v.y));
}

float finger_trace(vec2 d, float cloud, float mist) {
	// Short, slanted contacts follow the painted fingertips. Warmth clears
	// a softer area around them, with the smallest mark only partly wiped.
	d += vec2(cloud - 0.5, soft_noise(d / 4.) - 0.5) * 3.0;
	d.x += 0.38 * d.y;
	float pads = min(length((d - vec2(-18., -19.)) / vec2(7., 13.)),
		min(length((d - vec2(1., -15.)) / vec2(6.4, 11.)), length((d - vec2(18., -5.)) / vec2(4.6, 7.))));
	float warmth = 1.0 - smoothstep(0.5, 2.8, pads);
	return smoothstep(0., 0.6, mist) * (0.38 * warmth + 0.56 * (1.0 - smoothstep(0.42, 1.25, pads)));
}

// Work in pixels of the locked half of the original two-pose sheet.
vec2 sheet_uv(vec2 point, vec2 pixel_size) {
	return (point + vec2(768.0, 0.0)) * pixel_size;
}

float patch(vec2 p, vec2 lo, vec2 hi) {
	vec2 blend = smoothstep(lo - vec2(4.0), lo, p) * (1.0 - smoothstep(hi, hi + vec2(4.0), p));
	return blend.x * blend.y;
}

void fragment() {
	vec2 p = UV / TEXTURE_PIXEL_SIZE - vec2(768.0, 0.0);
	float gap = 7.0 * (1.0 - closure);
	float seam = 385.0;
	vec2 sample_pt = p;
	if (p.x < seam - gap) {
		sample_pt.x += gap * smoothstep(100.0, 340.0, p.x);
	}
	// Branches in the outer panes keep moving after the sash is secured.
	float outside = smoothstep(147.0, 157.0, sample_pt.x) * (1.0 - smoothstep(253.0, 264.0, sample_pt.x));
	outside *= 1.0 - smoothstep(455.0, 493.0, sample_pt.y);
	sample_pt.x += outside * 2.2 * sin(TIME * 1.6 + sample_pt.y * 0.018);
	vec4 paint = texture(TEXTURE, sheet_uv(sample_pt, TEXTURE_PIXEL_SIZE));
	// Reconstruct only the strip hidden by the painted hardware. Interpolating
	// along the grain preserves every vertical edge of the wooden stile.
	float bar = patch(sample_pt, vec2(281, 509), vec2(414, 603));
	vec4 above = texture(TEXTURE, sheet_uv(vec2(sample_pt.x, 503.0), TEXTURE_PIXEL_SIZE));
	vec4 below = texture(TEXTURE, sheet_uv(vec2(sample_pt.x, 609.0), TEXTURE_PIXEL_SIZE));
	vec4 grain = mix(above, below, smoothstep(503.0, 609.0, sample_pt.y));
	vec2 shaft = vec2(87.0, -58.0);
	vec2 radial = sample_pt - vec2(308.0, 605.0);
	float distance_to_open_arm = length(radial - shaft * clamp(dot(radial, shaft) / dot(shaft, shaft), 0.0, 1.0));
	float clean_pane = smoothstep(40.0, 47.0, distance_to_open_arm) * (1.0 - smoothstep(342.0, 351.0, sample_pt.x));
	vec4 unlatched = texture(TEXTURE, sample_pt * TEXTURE_PIXEL_SIZE);
	paint = mix(paint, mix(grain, unlatched, clean_pane), bar);
	float mount = patch(sample_pt, vec2(409, 475), vec2(460, 640));
	above = texture(TEXTURE, sheet_uv(vec2(sample_pt.x, 469.0), TEXTURE_PIXEL_SIZE));
	below = texture(TEXTURE, sheet_uv(vec2(sample_pt.x, 646.0), TEXTURE_PIXEL_SIZE));
	vec4 wood = mix(above, below, smoothstep(469.0, 646.0, sample_pt.y));
	// The original plate also overlaps the right pane. The neighbouring strip
	// of that pane carries the same roof and parapet at the same height.
	vec2 pane_pt = vec2(mix(461.0, 485.0, clamp((sample_pt.x - 419.0) / 66.0, 0.0, 1.0)), sample_pt.y);
	vec4 pane = texture(TEXTURE, sheet_uv(pane_pt, TEXTURE_PIXEL_SIZE));
	vec4 backing = mix(wood, pane, smoothstep(418.0, 421.0, sample_pt.x));
	paint = mix(paint, backing, mount);
	float pane_edge = patch(sample_pt, vec2(421.0, 475.0), vec2(484.0, 640.0));
	paint = mix(paint, pane, pane_edge);
	vec2 edges = pane_edges(sample_pt.x);
	float rim = min(sample_pt.x - edges.x, edges.y - sample_pt.x);
	if (rim > 0.0) {
		// A cold pane is already a little damp near its frame. Moist breath
		// clouds the glass as Kath leans in. Contact clears the film locally.
		float cloud = soft_noise(sample_pt / 18.) * 0.65 + soft_noise(sample_pt / 5.) * 0.35;
		float damp = (0.06 + 0.21 * exp(-rim / 11.)) * (0.4 + cloud);
		float wiped = 0.0;
		float fog = 0.0;
		for (int i = 0; i < 4; i++) {
			float mist = traces[i].z;
			vec2 d = p - traces[i].xy;
			if (mist <= 0.0 || pane_edges(traces[i].x).x != edges.x || length(d) >= 180.0) {
				continue;
			}
			vec2 q = (d - vec2(-13., -9.)) / vec2(80., 104.);
			q.x += q.y * 0.18;
			float edge = length(q) + (cloud - 0.5) * 0.39;
			float breath = 1.0 - smoothstep(0.12, 0.86 + 0.34 * mist, edge);
			fog = max(fog, sqrt(mist) * breath * (0.67 + 0.38 * cloud));
			wiped = max(wiped, finger_trace(d, cloud, mist));
		}
		float film = clamp((damp + fog) * (1.0 - wiped), 0.0, 1.0) * smoothstep(0., 1.8, rim);
		// Scatter nearby colours and lower contrast without a luminous white centre.
		vec2 blur = min(vec2(rim * 0.7, 4.), vec2(4.)) * film;
		vec3 scattered = (texture(TEXTURE, sheet_uv(sample_pt + blur, TEXTURE_PIXEL_SIZE)).rgb
			+ texture(TEXTURE, sheet_uv(sample_pt - blur, TEXTURE_PIXEL_SIZE)).rgb
			+ texture(TEXTURE, sheet_uv(sample_pt + vec2(blur.x, -blur.y), TEXTURE_PIXEL_SIZE)).rgb
			+ texture(TEXTURE, sheet_uv(sample_pt - vec2(blur.x, -blur.y), TEXTURE_PIXEL_SIZE)).rgb) * 0.25;
		// Avoid sampling the original catch beneath the reconstructed painted strip.
		float clean = 1.0 - patch(sample_pt, vec2(275., 469.), vec2(466., 646.));
		vec3 sky = mix(paint.rgb, scattered, 0.67 * film * clean);
		vec3 haze = mix(vec3(0.62, 0.70, 0.86), vec3(0.80, 0.84, 0.91), cloud);
		paint.rgb = mix(sky, haze, film * 0.71) + beads(sample_pt) * film;
	}
	// The keeper sits across the meeting seam on the other sash.
	vec2 keeper_pt = (p - vec2(362.0 - gap, 549.0)) / vec2(0.34, 0.32) + vec2(432.0, 510.0);
	float keeper = patch(keeper_pt, vec2(415.0, 483.0), vec2(449.0, 540.0));
	paint = mix(paint, texture(TEXTURE, sheet_uv(keeper_pt, TEXTURE_PIXEL_SIZE)), keeper);
	// Seat the smaller mounting plate on the wooden meeting stile.
	vec2 plate_pt = (p - vec2(397.0, 556.0)) / 0.64 + vec2(432.0, 556.0);
	vec2 q = abs(plate_pt - vec2(432.0, 557.0)) - vec2(14.0, 70.0);
	float plate = 1.0 - smoothstep(6.5, 8.0, length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0));
	paint = mix(paint, texture(TEXTURE, sheet_uv(plate_pt, TEXTURE_PIXEL_SIZE)), plate);
	float slit = step(seam - gap, p.x) * (1.0 - step(seam, p.x));
	paint.rgb = mix(paint.rgb, vec3(0.19, 0.28, 0.48), 0.85 * slit);
	COLOR = vec4(paint.rgb, paint.a * COLOR.a);
}
