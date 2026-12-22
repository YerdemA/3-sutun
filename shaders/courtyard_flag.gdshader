shader_type spatial;
render_mode cull_disabled, unshaded;
uniform bool emblem = true;

void vertex() {
	float phase = TIME*2.2 - UV.x*8.5;
	VERTEX.z += UV.x * (0.23*sin(phase)+0.09*sin(phase*2.0+UV.y*2.0));
	VERTEX.y += UV.x * (0.082*cos(phase) - 0.21);
}

void fragment() {
	vec2 p = UV * vec2(1.5,1.0) - vec2(0.5,0.5);
	bool moon = length(p)<0.25 && length(p-vec2(0.0625,0.0))>0.2;
	p.x -= 0.37;
	float angle = atan(p.y,-p.x);
	float sector = mod(angle+0.628319,1.256637)-0.628319;
	bool star = length(p)*cos(abs(sector)-1.256637)<0.0386;
	vec3 fabric = emblem && !moon && !star ? vec3(0.61,0.009,0.028) : vec3(0.965,0.86,0.719);
	ALBEDO = fabric * (0.8+0.17*cos(TIME*2.2-UV.x*8.5));
}
