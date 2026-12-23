shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}

void fragment() {
	float h = 1.0 - UV.y;
	float x = UV.x - 0.5;
	float t = TIME * 1.36;
	float fade = smoothstep(0.0, 0.09, h) * (1.0 - smoothstep(0.28, 1.0, h));
	float mist = 0.0;
	for (int i=0; i<3; i++) {
		float phase = float(i) * 2.1;
		float wave = sin(h*9.0 - t + phase) + 0.5*sin(h*13.0 - t*1.2 + phase);
		float d = x - 0.115 * (float(i)-1.0) - wave * (0.025 + h*0.11);
		mist += (1.0 - smoothstep(0.0, 0.06 + h*0.11, abs(d))) * (0.68 + 0.3*cos(phase+h*10.0-t));
	}
	ALBEDO = vec3(0.92,0.82,0.69);
	ALPHA = mist * fade * 0.36;
}
