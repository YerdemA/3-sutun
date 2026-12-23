shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

// Light that leaks out of a doorway. `spill` lays it on the floor in front of the door.

uniform vec3 tint : source_color = vec3(0.5, 0.68, 1.0);
uniform float energy = 0.0;
uniform bool spill = false;

void fragment() {
	float sides = smoothstep(0.0, 0.12, UV.x) * smoothstep(0.0, 0.12, 1.0 - UV.x);
	float flat_light = 0.93 + 0.07 * sin(TIME * 9.0) * sin(TIME * 3.7);
	// Brighter where the light inside hangs, softer at the edges of the opening.
	float shape = mix(1.15, 0.6, smoothstep(0.1, 1.0, UV.y)) * mix(0.75, 1.0, sides);
	if (spill) {
		shape = sides * pow(1.0 - UV.y, 3.0);
	}
	ALBEDO = tint * energy * shape * flat_light;
}
