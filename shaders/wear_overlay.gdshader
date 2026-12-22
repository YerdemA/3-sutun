shader_type spatial;
render_mode blend_mul, unshaded, fog_disabled, shadows_disabled, depth_draw_never;

// Laid over models that keep their own material.
#include "res://shaders/wear.gdshaderinc"

uniform float wear : hint_range(0.0, 1.0) = 1.0;
varying vec3 world;
varying vec3 axis;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	axis = abs(normalize(mat3(MODEL_MATRIX) * NORMAL));
}

void fragment() {
	ALBEDO = wear_tint(world, axis, max(world.y, 0.0), wear);
}
