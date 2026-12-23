shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never;

// Two panes, softened at the edges by the morning haze.
void fragment() {
	vec2 p = UV - vec2(0.5);
	p.x += p.y * 0.15;
	vec2 edge = smoothstep(vec2(0.305, 0.403), vec2(0.392, 0.49), abs(p));
	float post = smoothstep(0.002, 0.041, abs(p.x));
	ALBEDO = vec3(1.0, 0.654, 0.286);
	ALPHA = (1.0 - edge.x) * (1.0 - edge.y) * (0.12 + 0.26 * post);
}
