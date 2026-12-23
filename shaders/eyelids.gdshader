shader_type canvas_item;

// Two lids that come down from above and up from below, softer in the corners.
uniform float closed : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	float side = (UV.x - 0.5) * 2.0;
	// The gap between the lids is a flat lens.
	float gap = (1.0 - closed) * 1.25 * (1.0 - 0.34 * side * side);
	float away = abs(UV.y - 0.54) * 2.0;
	float lid = smoothstep(gap - 0.12 - 0.18 * closed, gap + 0.03, away);
	// Tired eyes lose the light before they are shut.
	float dim = 0.55 * closed * closed;
	COLOR = vec4(0.012, 0.006, 0.006, closed <= 0.0 ? 0.0 : max(max(lid, dim), smoothstep(0.93, 1.0, closed)));
}
