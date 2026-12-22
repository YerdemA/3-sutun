shader_type spatial;
render_mode unshaded, fog_disabled;

uniform sampler2D screen : hint_screen_texture, filter_linear, repeat_disable;

void fragment() {
	vec2 step_uv = vec2(0.6) / VIEWPORT_SIZE;
	vec2 dx = vec2(step_uv.x, 0.0);
	vec2 dy = vec2(0.0, step_uv.y);
	vec3 neighbours = texture(screen, SCREEN_UV + dx).rgb + texture(screen, SCREEN_UV - dx).rgb
		+ texture(screen, SCREEN_UV + dy).rgb + texture(screen, SCREEN_UV - dy).rgb;
	ALBEDO = texture(screen, SCREEN_UV).rgb * 0.52 + neighbours * 0.12;
	ALPHA = 1.0;
}
