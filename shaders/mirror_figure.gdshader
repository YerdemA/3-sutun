shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled, cull_disabled;

// Somebody tall and dark who is only there on the other side of the glass. No face.
uniform float presence : hint_range(0.0, 1.0) = 0.0;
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

void fragment() {
	vec2 at = vec2((UV.x - 0.5) * 1.3, UV.y * 2.35);
	at.x += (grain(vec2(at.y * 7.0, TIME * 1.3)) - 0.5) * 0.05;
	// The head hangs a little to one side.
	float head = length((at - vec2(0.03, 0.2)) / vec2(0.125, 0.18)) - 1.0;
	float slope = smoothstep(0.3, 0.62, at.y);
	float wide = mix(0.055, 0.36, slope) - 0.11 * smoothstep(0.7, 2.3, at.y);
	float body = max((abs(at.x) - wide) / 0.3, (0.3 - at.y) * 4.0);
	// Arms that are too long.
	float hand = abs(abs(at.x) - 0.37 - 0.03 * sin(at.y * 2.0)) - 0.045;
	float arm = max(hand / 0.3, max(0.62 - at.y, at.y - 1.72) * 4.0);
	float edge = min(min(head, body), arm);
	float fray = 0.10 + 0.14 * grain(at * 9.0 + vec2(0.0, -TIME * 0.5));
	ALBEDO = tint;
	ALPHA = presence * (1.0 - smoothstep(0.0, fray, edge)) * (1.0 - 0.75 * smoothstep(2.0, 2.35, at.y));
}
