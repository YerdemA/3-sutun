shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled, cull_disabled;

// Somebody dark who is only there on the other side of the glass. No face, and never the
// same shape twice in a row.
uniform float presence : hint_range(0.0, 1.0) = 0.0;
// 0 tall, 1 on all fours, 2 from the ceiling, 3 the long neck, 4 too many arms
// 5 folded over, 6 trailing veil, 7 two heads sharing a shoulder
uniform int form = 0;
uniform vec3 tint : source_color = vec3(0.004, 0.004, 0.007);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5453);
}

float grain(vec2 p) {
	vec2 cell = floor(p);
	vec2 part = smoothstep(0.0, 1.0, fract(p));
	return mix(
		mix(hash(cell), hash(cell + vec2(1.0, 0.0)), part.x),
		mix(hash(cell + vec2(0.0, 1.0)), hash(cell + vec2(1.0, 1.0)), part.x),
		part.y
	);
}

float ball(vec2 at, vec2 middle, vec2 size) {
	return length((at - middle) / size) - 1.0;
}

// A limb from one point to another, thinner towards its end.
float limb(vec2 at, vec2 from, vec2 to, float thick) {
	vec2 way = to - from;
	float share = clamp(dot(at - from, way) / dot(way, way), 0.0, 1.0);
	return (length(at - from - way * share) - thick * mix(1.0, 0.55, share)) / 0.3;
}

float tall(vec2 at) {
	// The head hangs a little to one side.
	float head = ball(at, vec2(0.03, 0.2), vec2(0.125, 0.18));
	float slope = smoothstep(0.3, 0.62, at.y);
	float wide = mix(0.055, 0.36, slope) - 0.11 * smoothstep(0.7, 2.3, at.y);
	float body = max((abs(at.x) - wide) / 0.3, (0.3 - at.y) * 4.0);
	// Arms that are too long.
	float hand = abs(abs(at.x) - 0.37 - 0.03 * sin(at.y * 2.0)) - 0.045;
	return min(min(head, body), max(hand / 0.3, max(0.62 - at.y, at.y - 1.72) * 4.0));
}

float crawling(vec2 at) {
	float head = ball(at, vec2(-0.1, 1.42), vec2(0.13, 0.17));
	float back = ball(at, vec2(0.06, 1.42), vec2(0.4, 0.2));
	float edge = min(head, back);
	edge = min(edge, limb(at, vec2(-0.3, 1.42), vec2(-0.52, 1.05), 0.07));
	edge = min(edge, limb(at, vec2(-0.52, 1.05), vec2(-0.46, 2.3), 0.055));
	edge = min(edge, limb(at, vec2(0.34, 1.42), vec2(0.58, 1.1), 0.07));
	edge = min(edge, limb(at, vec2(0.58, 1.1), vec2(0.5, 2.3), 0.055));
	edge = min(edge, limb(at, vec2(-0.12, 1.5), vec2(-0.2, 2.3), 0.05));
	return min(edge, limb(at, vec2(0.2, 1.5), vec2(0.24, 2.3), 0.05));
}

float hanging(vec2 at) {
	float head = ball(at, vec2(-0.02, 1.02), vec2(0.12, 0.17));
	float slope = 1.0 - smoothstep(0.5, 0.86, at.y);
	float body = max((abs(at.x) - mix(0.05, 0.26, slope)) / 0.3, (at.y - 0.92) * 4.0);
	float edge = min(head, body);
	edge = min(edge, limb(at, vec2(-0.24, 0.66), vec2(-0.33, 1.5), 0.05));
	return min(edge, limb(at, vec2(0.24, 0.66), vec2(0.29, 1.62), 0.05));
}

float long_neck(vec2 at) {
	float sway = 0.16 * sin(at.y * 2.6 + 0.5);
	// The head has sunk forward on it, longer than wide.
	float head = ball(mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * (at - vec2(0.1, 0.3)), vec2(0.0), vec2(0.1, 0.17));
	float thick = mix(0.045, 0.09, smoothstep(0.75, 1.1, at.y));
	float neck = max((abs(at.x - sway) - thick) / 0.3, max(0.3 - at.y, at.y - 1.1) * 4.0);
	float wide = mix(0.05, 0.25, smoothstep(0.92, 1.2, at.y));
	float body = max((abs(at.x - 0.02) - wide) / 0.3, (0.94 - at.y) * 4.0);
	return min(min(head, neck), body);
}

float many_arms(vec2 at) {
	float head = ball(at, vec2(0.0, 0.62), vec2(0.13, 0.17));
	float wide = 0.23 - 0.06 * smoothstep(1.1, 2.3, at.y);
	float edge = min(head, max((abs(at.x) - wide) / 0.3, (0.74 - at.y) * 4.0));
	vec2 side = vec2(abs(at.x), at.y);
	for (int i = 0; i < 3; i++) {
		float n = float(i);
		vec2 elbow = vec2(0.44 + 0.05 * n, 0.72 + 0.34 * n);
		edge = min(edge, limb(side, vec2(0.16, 0.9 + 0.16 * n), elbow, 0.05));
		edge = min(edge, limb(side, elbow, vec2(0.5 - 0.1 * n, 0.22 + 0.42 * n), 0.042));
	}
	return edge;
}

// A high spine, with the head hanging below the elbow.
float folded(vec2 at) {
	float edge = limb(at, vec2(-0.21, 1.4), vec2(-0.19, 0.54), 0.16);
	edge = min(edge, limb(at, vec2(-0.19, 0.54), vec2(0.22, 0.73), 0.125));
	edge = min(edge, limb(at, vec2(0.22, 0.73), vec2(0.31, 1.02), 0.078));
	edge = min(edge, ball(at, vec2(0.32, 1.14), vec2(0.125, 0.18)));
	edge = min(edge, limb(at, vec2(0.14, 0.68), vec2(0.05, 1.66), 0.047));
	edge = min(edge, limb(at, vec2(-0.27, 1.29), vec2(-0.4, 2.35), 0.094));
	return min(edge, limb(at, vec2(-0.14, 1.28), vec2(-0.04, 2.35), 0.074));
}

// A narrow crown under cloth that splits into strips as it falls.
float veil(vec2 at) {
	float x = at.x + 0.06 * sin(at.y * 3.0);
	float edge = ball(vec2(x, at.y), vec2(0.0, 0.36), vec2(0.14, 0.21));
	float width = 0.13 + 0.38 * smoothstep(0.35, 1.95, at.y);
	float hem = 1.84 + 0.31 * sin(x * 47.0) + 0.22 * cos(x * 19.0);
	float cloth = max(abs(x) - width, max(0.34 - at.y, at.y - hem));
	return min(edge, min(cloth / 0.3, limb(at, vec2(0.02, 1.35), vec2(0.06, 2.35), 0.13)));
}

// One body, two necks of different lengths, leaning apart.
float joined(vec2 at) {
	float edge = ball(at, vec2(-0.22, 0.31), vec2(0.115, 0.17));
	edge = min(edge, ball(at, vec2(0.29, 0.58), vec2(0.14, 0.18)));
	edge = min(edge, limb(at, vec2(-0.12, 0.91), vec2(-0.22, 0.34), 0.09));
	edge = min(edge, limb(at, vec2(0.08, 0.98), vec2(0.28, 0.63), 0.105));
	edge = min(edge, limb(at, vec2(-0.24, 0.92), vec2(0.28, 1.01), 0.145));
	edge = min(edge, limb(at, vec2(-0.31, 0.92), vec2(-0.47, 1.99), 0.066));
	return min(edge, limb(at, vec2(0.0, 1.13), vec2(0.09, 2.35), 0.32));
}

void fragment() {
	vec2 at = vec2((UV.x - 0.5) * 1.3, UV.y * 2.35);
	at.x += (grain(vec2(at.y * 7.0, TIME * 1.3)) - 0.5) * 0.05;
	float edge = tall(at);
	if (form == 1) {
		edge = crawling(at);
	} else if (form == 2) {
		edge = hanging(at);
	} else if (form == 3) {
		edge = long_neck(at);
	} else if (form == 4) {
		edge = many_arms(at);
	} else if (form == 5) {
		edge = folded(at);
	} else if (form == 6) {
		edge = veil(at);
	} else if (form == 7) {
		edge = joined(at);
	}
	float fray = 0.10 + 0.14 * grain(at * 9.0 + vec2(0.0, -TIME * 0.5));
	float border = 1.0 - smoothstep(0.55, 0.65, abs(UV.x - 0.5) * 1.3);
	float low = form == 2 ? smoothstep(0.05, 0.6, at.y) : 1.0 - 0.75 * smoothstep(2.0, 2.35, at.y);
	ALBEDO = tint;
	ALPHA = presence * (1.0 - smoothstep(0.0, fray, edge)) * border * low;
}
