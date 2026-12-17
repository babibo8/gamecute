shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D frame : source_color, filter_linear_mipmap, repeat_disable;
#include "res://game/detail.gdshaderinc"

void fragment() {
	vec4 coat = detailed(frame, UV) * COLOR;
	ALBEDO = coat.rgb;
	ALPHA = coat.a;
}
