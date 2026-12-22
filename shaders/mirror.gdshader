shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled;

// What the mirror camera sees. Each of the four lights owns a part of the glass.
uniform sampler2D view : source_color, filter_nearest;
uniform vec4 lights = vec4(1.0);

void fragment() {
	vec2 uv = vec2(1.0 - UV.x, UV.y);
	vec4 near = max(vec4(0.0), 1.0 - abs(UV.x * 4.0 - vec4(0.5, 1.5, 2.5, 3.5)));
	float level = dot(near, lights) / max(dot(near, vec4(1.0)), 0.001);
	ALBEDO = texture(view, uv).rgb * vec3(0.86, 0.93, 0.92) * mix(0.02, 1.0, level);
}
