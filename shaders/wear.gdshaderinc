// Age and dirt for walls, floors and ceilings, drawn in coarse pixels. Returns what to
// multiply the colour with. `h` is the height above the nearest floor.
float wear_hash(vec2 cell) {
	vec3 p = fract(vec3(cell.xyx) * 0.1031);
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

float wear_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(vec2(0.0), vec2(1.0), fract(p));
	return mix(mix(wear_hash(i), wear_hash(i + vec2(1.0, 0.0)), f.x),
		mix(wear_hash(i + vec2(0.0, 1.0)), wear_hash(i + 1.0), f.x), f.y);
}

vec3 wear_tint(vec3 world, vec3 axis, float h, float amount) {
	vec3 p = floor(world * 36.0) / 36.0;
	h = floor(h * 36.0) / 36.0;
	vec3 dirt = vec3(1.0);
	if (axis.y > 0.6) {
		float worn = wear_noise(p.xz * 1.3) * 0.6 + wear_noise(p.xz * 5.1) * 0.4;
		// Old water stains with a darker rim, on ceilings and floors alike.
		float damp = wear_noise(p.xz * 0.62 + 7.3) * 0.75 + wear_noise(p.xz * 3.1) * 0.25;
		float rim = smoothstep(0.62, 0.66, damp) * (1.0 - smoothstep(0.66, 0.73, damp));
		dirt *= 1.0 - 0.3 * worn;
		dirt *= mix(vec3(1.0), vec3(0.79, 0.71, 0.56), smoothstep(0.62, 0.68, damp) * 0.6);
		dirt *= mix(vec3(1.0), vec3(0.6, 0.49, 0.34), rim * 0.7);
	} else {
		float u = axis.x > 0.6 ? p.z : p.x;
		float blotch = wear_noise(vec2(u, h) * 1.7) * 0.6 + wear_noise(vec2(u, h) * 6.3) * 0.4;
		float foot = smoothstep(0.75, 0.0, h) * (0.35 + 0.65 * blotch);
		float run = smoothstep(0.63, 0.86, wear_noise(vec2(u * 2.7, h * 0.22)));
		run *= smoothstep(0.7, 2.9, h);
		float peel = smoothstep(0.7, 0.72, wear_noise(vec2(u, h) * 2.3 + 19.0) * 0.8
			+ wear_noise(vec2(u, h) * 11.0) * 0.2);
		dirt *= 1.0 - 0.22 * blotch;
		dirt *= mix(vec3(1.0), vec3(0.42, 0.38, 0.32), foot * 0.75);
		dirt *= mix(vec3(1.0), vec3(0.6, 0.52, 0.38), run * 0.65);
		dirt *= mix(vec3(1.0), vec3(0.72, 0.71, 0.68), peel * 0.7);
	}
	return mix(vec3(1.0), dirt, amount);
}
