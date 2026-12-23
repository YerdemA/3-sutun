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
	// Tarnish stays on the pane as the reflected scene moves.
	vec2 edge = min(UV, 1.0 - UV);
	vec2 cell = floor(UV * vec2(170.0, 136.0));
	float grain = fract(52.982 * fract(dot(cell, vec2(0.06711, 0.00584))));
	float rim = 1.0 - smoothstep(0.0, 0.024 + grain * 0.038, min(edge.x, edge.y));
	float wipe = length((UV - vec2(0.31, 0.92)) * vec2(0.94, 1.2));
	float film = (1.0 - smoothstep(0.0, 0.034, abs(wipe - 0.48))) * grain;
	ALBEDO *= 1.0 - rim * (0.14 + 0.36 * grain);
	ALBEDO += level * vec3(0.026, 0.029, 0.028) * film;
}
