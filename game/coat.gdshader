shader_type spatial;
render_mode unshaded, cull_disabled;
uniform float rim = 0.;
uniform sampler2D frame : source_color, filter_linear_mipmap, repeat_disable;
#include "res://game/detail.gdshaderinc"

void fragment() {
	vec4 coat = detailed(frame, UV) * COLOR;
	vec2 delta = vec2(2.9,4.2)/vec2(textureSize(frame,0));
	float edge = max(0.,coat.a-texture(frame,UV-delta).a);
	float backlight = smoothstep(.02,.64,edge)*(1.-smoothstep(.57,1.,UV.y));
	ALBEDO = coat.rgb + vec3(.62,.29,.079)*rim*backlight;
	ALPHA = coat.a;
}
