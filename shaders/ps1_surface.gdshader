shader_type spatial;
render_mode diffuse_lambert, specular_disabled;

uniform vec4 tint : source_color = vec4(1.0);

void vertex() {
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
}
