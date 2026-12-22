shader_type sky;

float hash(vec2 p) {
	vec3 v = fract(p.xyx * vec3(0.1031,0.11369,0.13787));
	v += dot(v,v.yzx+19.19);
	return fract((v.x+v.y)*v.z);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(vec2(0.0), vec2(1.0), fract(p));
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),
		mix(hash(i+vec2(0,1)),hash(i+1.0),f.x),f.y);
}

void sky() {
	float h = max(EYEDIR.y,0.0);
	vec3 base = mix(vec3(1.0,0.62,0.35),vec3(0.22,0.33,0.54),smoothstep(0.0,0.59,h));
	vec2 uv = EYEDIR.xz / (h+0.13) * vec2(1.4,3.5);
	float clouds = noise(uv)*0.55 + noise(uv*2.6)*0.31 + noise(uv*6.7)*0.14;
	vec3 cloud = mix(vec3(0.95,0.538,0.354),vec3(0.44,0.418,0.52),h);
	COLOR = mix(base,cloud,smoothstep(0.46,0.73,clouds)*0.87);
}
