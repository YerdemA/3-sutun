shader_type spatial;
render_mode cull_disabled;

// The exam paper. Every round it has been through more: smears, ink over the lost rows,
// and a tear that eats its way up from the lower edge.
uniform vec3 paper : source_color = vec3(0.95, 0.86, 0.69);
uniform vec3 ink : source_color = vec3(0.028, 0.03, 0.055);
uniform float damage : hint_range(0.0, 1.0) = 0.0;
// Upper edge of the inked rows, in metres from the middle. Beyond the paper without ink.
uniform float ink_from = 1.0;
uniform float tear_from = 1.0;
uniform float seed = 0.0;

varying vec3 at;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(41.3, 289.1)) + seed) * 43758.5453);
}

float noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 part = smoothstep(0.0, 1.0, fract(p));
	return mix(
		mix(hash(cell), hash(cell + vec2(1.0, 0.0)), part.x),
		mix(hash(cell + vec2(0.0, 1.0)), hash(cell + vec2(1.0, 1.0)), part.x),
		part.y
	);
}

float cloud(vec2 p) {
	return noise(p) * 0.6 + noise(p * 2.3 + 7.0) * 0.28 + noise(p * 5.1 + 3.0) * 0.12;
}

void vertex() {
	at = VERTEX;
}

void fragment() {
	vec2 p = at.xz;
	float ragged = (cloud(p * vec2(24.0, 9.0)) - 0.5) * 0.05 + (noise(p * 190.0) - 0.5) * 0.006;
	float torn = p.y - tear_from + ragged + p.x * 0.22;
	if (torn > 0.0) {
		discard;
	}
	vec3 color = paper * (0.93 + 0.07 * cloud(p * 60.0));
	// Fingers have rubbed over the print.
	float smear = smoothstep(0.62, 0.9, cloud(p * vec2(16.0, 60.0) + 11.0));
	color = mix(color, paper * 0.62, smear * damage * 0.8);
	color *= 1.0 - 0.3 * damage * smoothstep(0.45, 0.8, cloud(p * 11.0 + 2.0));
	// Splashes on all of it, then whole rows drowned.
	float splash = smoothstep(0.8 - 0.1 * damage, 0.83 - 0.1 * damage, cloud(mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * p * 62.0 + 5.0));
	float flood = smoothstep(-0.012, 0.012, p.y - ink_from + (cloud(p * 34.0) - 0.5) * 0.07);
	float gap = smoothstep(0.70, 0.78, cloud(p * 27.0 + 31.0));
	float wet = max(splash * step(0.2, damage), flood * (1.0 - gap));
	color = mix(color, ink, wet);
	// The white core of the paper shows along the tear.
	color = mix(color, vec3(0.97, 0.95, 0.9), smoothstep(-0.006, -0.001, torn));
	ALBEDO = color;
	ROUGHNESS = mix(0.85, 0.28, wet);
	SPECULAR = 0.3;
}
