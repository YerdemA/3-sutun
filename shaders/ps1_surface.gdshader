shader_type spatial;
render_mode diffuse_lambert, specular_disabled;

uniform vec4 tint : source_color = vec4(1.0);
uniform int finish = 0;
varying vec3 world;

float hash(vec2 cell) {
	vec3 p = fract(vec3(cell.xyx) * 0.1031);
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec4 clip = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	// Keep depth intact and avoid dividing at the camera plane.
	if (clip.w > 0.0) {
		vec2 pixels = (clip.xy / clip.w * 0.5 + 0.5) * VIEWPORT_SIZE;
		clip.xy = (round(pixels) / VIEWPORT_SIZE * 2.0 - 1.0) * clip.w;
	}
	POSITION = clip;
}

void fragment() {
	ALBEDO = tint.rgb;
	if (finish == 1) {
		vec2 tile = (world.xz + vec2(2.15, 6.5)) / 0.595;
		vec2 edge = abs(fract(tile) - 0.5);
		vec2 line = smoothstep(vec2(0.489) - fwidth(tile) * 0.35, vec2(0.5), edge);
		ALBEDO *= (0.93 + 0.08 * hash(floor(tile))) * (1.0 - 0.39 * max(line.x, line.y));
	} else if (finish == 2) {
		float grain = world.x + world.z + sin(world.y * 5.0 + world.x) * 0.006;
		ALBEDO *= 0.84 + hash(vec2(floor(grain * 95.0), floor(world.y * 1.5))) * 0.25;
	} else if (finish == 3) {
		vec2 uv = (world.xz + world.y * 0.42) * 9.0;
		uv += 0.32 * sin(uv.yx * 2.7);
		float dye = hash(floor(uv));
		vec3 print_color = dye < 0.18 ? vec3(0.19, 0.49, 0.56) : vec3(0.28, 0.15, 0.09);
		ALBEDO = dye > 0.45 ? vec3(0.78, 0.68, 0.55) : print_color;
		ALBEDO *= 0.91 + 0.09 * sin(world.z * 38.0 + sin(world.x * 9.0));
	} else if (finish == 4) {
		vec2 grid = world.xy * vec2(14.0, 11.0);
		bool lit = hash(floor(grid)) > 0.86 && world.y < 1.48;
		bool pane = all(lessThan(abs(fract(grid) - 0.5), vec2(0.21, 0.24)));
		EMISSION = lit && pane ? vec3(0.8, 0.46, 0.18) : vec3(0.016, 0.042, 0.09) * world.y;
	} else if (finish == 5) {
		EMISSION = vec3(1.3, 1.24, 1.08);
	} else if (finish == 6) {
		ALBEDO *= 0.78 + 0.22 * sin(world.x * 53.0);
	}
}
