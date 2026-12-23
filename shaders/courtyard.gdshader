shader_type spatial;
render_mode diffuse_lambert, specular_disabled;

uniform vec4 tint : source_color = vec4(1.0);
uniform int finish = 0;
uniform vec3 garden_origin;
varying vec3 world;
varying vec3 axis;

float hash(vec2 p) {
	vec3 v = fract(p.xyx * vec3(0.1031,0.11369,0.13787));
	v += dot(v, v.yzx + 19.19);
	return fract((v.x + v.y) * v.z);
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
	axis = abs(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	ALBEDO = tint.rgb;
	// Relative to the building, so its pattern is the same in every scene.
	vec3 site = world - garden_origin;
	vec2 wall = vec2(axis.x > 0.7 ? site.z : site.x, site.y);
	if (finish == 13 && axis.y < 0.5) {
		// Painted plinth and a rolled edge on the blank approach side of the booth.
		float y = site.y;
		float joint = step(0.985, fract(wall.x * 1.8));
		ALBEDO *= vec3(0.76, 0.81, 0.82) * (1.0 - joint * 0.25);
		if (y < 0.9 || (y > 0.94 && y < 0.98) || y > 2.7) {
			ALBEDO = vec3(0.043, 0.104, 0.114) * (1.0 - 0.24 * joint);
		}
	} else if (finish >= 11 && axis.y < 0.5) {
		vec2 grid = wall / vec2(2.45, 2.9);
		vec2 p = abs(fract(grid) - 0.5);
		float seed = hash(floor(grid) + floor(site.x * axis.x + site.z * axis.z));
		if (p.x < 0.285 && p.y < 0.24) {
			ALBEDO = vec3(0.028,0.039,0.065);
			if (seed > 0.47 && p.x > 0.018) {
				EMISSION = mix(vec3(1.0,0.46,0.13),vec3(0.98,0.82,0.54),seed*seed) * (finish == 12 ? 1.6 : 0.85);
			}
		}
	} else if (finish == 1 && axis.y < 0.5) {
		// Keep each bay on a single plane, including distant curtains and mullions.
		vec2 grid = (wall - vec2(0.0,1.2)) / vec2(3.3,3.6);
		vec2 id = floor(grid);
		vec2 p = (fract(grid) - vec2(0.5,0.55)) * vec2(3.3,3.6);
		vec2 edge = abs(p);
		float seed = hash(id);
		bool blank_return = axis.x > 0.7 && site.z > -2.5;
		ALBEDO *= 0.96 + 0.04 * hash(floor(wall*4.0));
		if (!blank_return && edge.x < 0.846 && edge.y < 0.766) {
			ALBEDO = vec3(0.095,0.071,0.068);
			if (edge.x < 0.759 && edge.y < 0.677 && edge.x > 0.036) {
				float shade = smoothstep(-0.69,0.68,p.y);
				ALBEDO = mix(vec3(0.026,0.044,0.06),vec3(0.15,0.205,0.26),shade);
				if (seed > 0.72) {
					EMISSION = vec3(1.0,0.56,0.218) * (0.48 + 0.31*shade);
				}
				if (p.x < seed*1.04 - 0.88 || p.x > 0.96 - hash(id+8.7)*0.78) {
					ALBEDO = mix(vec3(0.19,0.20,0.235),vec3(0.58,0.51,0.43),hash(id+4.0));
					ALBEDO *= 0.84 + 0.16*cos(p.x*38.0);
					EMISSION *= 0.28;
				}
				if (p.y > 0.47 || p.x < -0.61) {
					ALBEDO *= 0.42;
				}
			}
			if (p.y < -0.69) {
				ALBEDO = vec3(0.36,0.31,0.28);
			}
		}
	} else if (finish == 2) {
		vec2 uv = world.xz * vec2(1.65, 2.9);
		uv.x += 0.5 * mod(floor(uv.y),2.0);
		vec2 e = abs(fract(uv) - 0.5);
		float seams = smoothstep(0.449,0.495,max(e.x,e.y));
		ALBEDO *= (0.868+0.132*hash(floor(uv))) * (1.0 - 0.24*seams);
		// Snow gathers beside the raised beds and in the joints, away from foot traffic.
		if (site.z > 7.0 && site.z < 37.0 && axis.y > 0.85) {
			float broken = hash(floor(site.xz * 1.8)) * 0.45 + hash(floor(site.xz * 9.0)) * 0.35;
			float verge = smoothstep(4.5, 8.8, abs(site.x) + broken);
			float crust = smoothstep(0.44, 0.86, broken + seams * 0.18);
			float path = 9.4 - clamp((site.z - 8.8) / 17.4, 0.0, 1.0) * 3.8;
			float cleared = smoothstep(0.18, 1.3, abs(site.x - path));
			ALBEDO = mix(ALBEDO, vec3(0.63, 0.72, 0.87), verge * crust * cleared * 0.52);
		}
	} else if (finish == 3) {
		// Irregular laid stone with mortar between the two closest cells.
		vec2 uv = vec2(world.x + world.z,world.y) * vec2(2.65,3.84);
		if (axis.x > 0.8) { uv.x = world.z * 2.65; }
		vec2 d = vec2(4.0);
		float stone = 0.0;
		for(int x=-1;x<=1;x++) {
			for(int y=-1;y<=1;y++) {
				vec2 id = floor(uv) + vec2(float(x),float(y));
				vec2 delta = id + 0.17 + vec2(hash(id),hash(id+34.1))*0.66 - uv;
				float r = dot(delta,delta);
				if (r < d.x) {
					d.y = d.x;
					d.x = r;
					stone = hash(id + 2.73);
				} else { d.y = min(d.y,r); }
			}
		}
		ALBEDO *= mix(0.21,0.42+stone*1.01,smoothstep(0.045,0.095,d.y-d.x));
	} else if (finish == 4) {
		// Cut the building footprint out of the distant ground, including its shadow.
		if (site.z < 0.0 && site.z > -33.0 && abs(site.x) < 33.0) {
			discard;
		}
		float drift = hash(floor(world.xz*1.65)) + 0.44*hash(floor(world.xz*7.0));
		ALBEDO = mix(ALBEDO,vec3(0.84,0.9,0.98),smoothstep(0.06,0.47,drift));
	} else if (finish == 8) {
		float snow = fract(site.y * 1.18 + 0.21*hash(floor(site.xz*4.0)) + 0.12*sin(site.x*3.0+site.z));
		ALBEDO = mix(ALBEDO,vec3(0.64,0.74,0.88),smoothstep(0.55,0.81,snow) * smoothstep(0.18,0.4,axis.y));
	} else if (finish == 9 && axis.y > 0.8) {
		ALBEDO = mix(ALBEDO,vec3(0.88,0.92,1.0),smoothstep(0.0,0.2,hash(floor(world.xz*9.0))));
	} else if (finish == 5) {
		EMISSION = vec3(1.55,0.824,0.314);
	} else if (finish == 6) {
		ALBEDO *= 0.72 + 0.27*world.y/5.6;
		EMISSION = vec3(0.47,0.259,0.105) * step(2.08,world.y) * step(world.y,2.26);
	} else if (finish == 10) {
		// Dark ground floor glass: the night sky above, the pale yard below, thin joints.
		float height = clamp((site.y - 1.2) / 3.3,0.0,1.0);
		ALBEDO = mix(vec3(0.03,0.046,0.06),vec3(0.125,0.175,0.225),height*height);
		float streak = fract((site.x + site.y*0.55) * 0.21);
		ALBEDO *= 1.0 + 0.45*smoothstep(0.55,0.62,streak)*smoothstep(0.86,0.8,streak);
		ALBEDO += vec3(0.05,0.06,0.075) * smoothstep(0.1,0.0,height);
		// The joints continue the spacing of the iron bars between the pillars.
		float joint = abs(fract((abs(site.x) - 0.882)/1.139 + 0.5) - 0.5);
		ALBEDO *= 1.0 - 0.6*step(joint,0.012);
	} else if (finish == 7) {
		ALBEDO *= 0.84 + 0.16*step(0.18,fract(atan(world.z-15.0,world.x-12.0)*17.825));
	}
}
