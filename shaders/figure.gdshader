shader_type spatial;
render_mode diffuse_lambert, specular_disabled;

// People and hands. `presence` thins them out with a screen-door pattern.
uniform vec4 tint : source_color = vec4(1.0);
uniform float presence : hint_range(0.0, 1.0) = 1.0;
uniform float vivid : hint_range(0.0, 1.0) = 1.0;
uniform float warmth : hint_range(0.0, 1.0) = 0.0;
// Only for the pencil line: how much of it is drawn along U.
uniform float drawn : hint_range(0.0, 1.0) = 1.0;

const float PATTERN[16] = float[](
	0.03, 0.53, 0.16, 0.66,
	0.78, 0.28, 0.91, 0.41,
	0.22, 0.72, 0.09, 0.59,
	0.97, 0.47, 0.84, 0.34
);

void fragment() {
	ivec2 cell = ivec2(FRAGCOORD.xy) % 4;
	if (presence < PATTERN[cell.y * 4 + cell.x] || UV.x > drawn) {
		discard;
	}
	float gray = dot(tint.rgb, vec3(0.3, 0.55, 0.15));
	ALBEDO = mix(vec3(gray * 0.8 + 0.04), tint.rgb, vivid);
	EMISSION = (ALBEDO * 0.7 + vec3(0.3, 0.17, 0.07) * warmth) * warmth;
}
