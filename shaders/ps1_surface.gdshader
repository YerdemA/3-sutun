shader_type spatial;
render_mode diffuse_lambert, specular_disabled;

uniform vec4 tint : source_color = vec4(1.0);
uniform int finish = 0;
varying vec3 world;
varying vec3 local;
varying vec3 axis;

float hash(vec2 cell) {
	vec3 p = fract(vec3(cell.xyx) * 0.1031);
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

void vertex() {
	local = VERTEX;
	axis = abs(mat3(MODEL_MATRIX) * NORMAL);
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
	if (finish == 1 || finish == 7 || finish == 10) {
		vec2 plane = axis.y > 0.6 ? world.xz : (axis.x > 0.6 ? world.zy : world.xy);
		vec2 tile = (plane + vec2(2.15, 6.5)) / (finish == 7 ? 0.335 : 0.595);
		vec2 edge = abs(fract(tile) - 0.5);
		vec2 line = smoothstep(vec2(0.489) - fwidth(tile) * 0.35, vec2(0.5), edge);
		ALBEDO *= (0.93 + 0.08 * hash(floor(tile))) * (1.0 - 0.39 * max(line.x, line.y));
	} else if (finish == 2) {
		float grain = local.x + local.z + sin(local.y * 5.0 + local.x) * 0.006;
		ALBEDO *= 0.84 + hash(vec2(floor(grain * 95.0), floor(local.y * 1.5))) * 0.25;
	} else if (finish == 3) {
		// Rounded four-lobed print, continuous over the folded fabric.
		vec2 uv = vec2(world.x + world.y, world.z) * 5.7;
		uv += 0.045 * sin(uv.yx * 3.0);
		float dye = hash(floor(uv));
		vec2 p = fract(uv) - 0.5;
		float angle = dye * 3.14;
		p = abs(mat2(vec2(cos(angle),sin(angle)),vec2(-sin(angle),cos(angle))) * p);
		float d = min(length(vec2(max(p.x,p.y) - 0.264, min(p.x,p.y))) - 0.142,
			min(p.x,p.y) - 0.069);
		vec3 ink = dye < 0.16 ? vec3(0.18,0.54,0.75) :
			(dye < 0.52 ? vec3(0.32,0.17,0.11) : vec3(0.84,0.77,0.62));
		ALBEDO = mix(ink, vec3(0.52,0.41,0.34), smoothstep(-0.026,0.026,max(d,length(p)-0.415)));
		ALBEDO *= 0.93 + 0.07 * sin(world.z * 38.0 + sin(world.x * 9.0));
	} else if (finish == 4) {
		vec2 grid = (axis.x > 0.6 ? world.zy : world.xy) * vec2(14.0, 11.0);
		bool lit = hash(floor(grid)) > 0.86 && world.y < 1.48;
		bool pane = all(lessThan(abs(fract(grid) - 0.5), vec2(0.21, 0.24)));
		EMISSION = lit && pane ? vec3(0.8, 0.46, 0.18) : vec3(0.016, 0.042, 0.09) * world.y;
	} else if (finish == 5) {
		EMISSION = vec3(1.3, 1.24, 1.08);
	} else if (finish == 6) {
		ALBEDO *= 0.78 + 0.22 * sin(world.x * 53.0);
	} else if (finish == 8) {
		float stripe = fract(world.z * 9.0);
		ALBEDO = stripe < 0.17 ? vec3(0.28,0.45,0.55) :
			(stripe < 0.55 ? vec3(0.84,0.68,0.57) : vec3(0.64,0.39,0.34));
	} else if (finish == 9) {
		ALBEDO += vec3(0.19) * smoothstep(0.1, 0.9, VIEW.y + 0.55);
	} else if (finish == 11) {
		vec2 p = world.zy * 4.0;
		float vein = sin(p.x + 1.7*p.y + sin(p.x*1.7) + 0.2*sin(p.y*8.0));
		ALBEDO += vec3(0.09) * smoothstep(0.96,1.0,vein) * hash(floor(p*23.0));
	} else if (finish == 12) {
		ALBEDO *= 0.91 + 0.12 * hash(vec2(floor(local.y*160.0),0.0));
		ALBEDO += vec3(0.18) * pow(abs(dot(VIEW,NORMAL)),12.0);
	} else if (finish == 13) {
		EMISSION = tint.rgb;
	} else if (finish == 14) {
		ALBEDO = vec3(0.33,0.026,0.018) * (0.87 + 0.22 * hash(floor(world.xz * 48.0)));
	}
}
