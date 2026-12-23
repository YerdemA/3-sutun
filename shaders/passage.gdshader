shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled;

// The other side of a passage. The camera there already looks through this very pane.
uniform sampler2D view : source_color, filter_nearest;

void fragment() {
	ALBEDO = texture(view, UV).rgb;
}
