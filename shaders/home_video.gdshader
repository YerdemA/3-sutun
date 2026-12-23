shader_type spatial;
render_mode unshaded, cull_disabled;

// An old home video on a smart board: smeared color, lines, noise and a picture that slips.
uniform sampler2D film : source_color, filter_nearest, repeat_disable;
uniform float power : hint_range(0.0, 1.0) = 0.0;
// 1 is a frozen picture that breaks up.
uniform float damage : hint_range(0.0, 1.0) = 0.0;
uniform vec4 idle_tint : source_color = vec4(0.012, 0.016, 0.022, 1.0);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	float frame = floor(TIME * 12.0);
	vec2 uv = UV;
	float line = floor(uv.y * 144.0);
	uv.x += (hash(vec2(line, frame)) - 0.5) * (0.004 + 0.05 * damage);
	// A torn band climbs through the picture now and then.
	float band = fract(TIME * 0.11 + 0.3);
	float torn = smoothstep(0.045, 0.0, abs(uv.y - band));
	uv.x += torn * (0.02 + 0.12 * damage) * sin(line * 1.7 + frame);
	float slip = step(0.985 - 0.2 * damage, hash(vec2(frame, 3.0)));
	uv.y = fract(uv.y + slip * 0.012);
	vec3 color = texture(film, uv).rgb;
	vec3 smear = texture(film, uv + vec2(0.011, 0.0)).rgb;
	color = vec3(mix(color.r, smear.r, 0.7), color.g, mix(color.b, texture(film, uv - vec2(0.009, 0.0)).b, 0.6));
	float gray = dot(color, vec3(0.3, 0.55, 0.15));
	color = mix(vec3(gray), color, 0.72) * vec3(1.06, 0.98, 0.84);
	color += (hash(floor(UV * vec2(256.0, 144.0)) + frame) - 0.5) * (0.09 + 0.35 * damage + 0.3 * torn);
	color *= 0.86 + 0.14 * step(0.5, fract(UV.y * 72.0));
	vec2 edge = UV - 0.5;
	color *= 1.0 - 1.1 * dot(edge, edge);
	ALBEDO = mix(idle_tint.rgb, max(color, vec3(0.0)), power);
}
