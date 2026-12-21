shader_type canvas_item;
#include "res://game/detail.gdshaderinc"
uniform float seconds;
uniform bool reef;
uniform vec2 focus;
uniform float zoom = 1.0;

void fragment() {
	vec2 p = (UV - vec2(.5,.41))/zoom + vec2(.5,.41) + focus;
	vec3 base = detailed(TEXTURE,p).rgb;
	float t = seconds;
	float water = reef ? 1.0 : smoothstep(.17,.25,p.x)*smoothstep(.16,.25,1.-p.x)
		*(1.-smoothstep(.41,.57,p.y)) * smoothstep(.06,.17,p.y);
	// Rays fan out from the bright opening at the water surface.
	float x = (p.x-.47)/(1.+.93*p.y);
	float bands = sin(54.*x+.52*t)+.52*sin(111.*x-.71*t)+.34*sin(169.*x+.31*t);
	float beams = .035+.15*smoothstep(.42,1.9,bands);
	vec2 floor_uv = vec2(p.x*26.,p.y*58.)/(.8+p.y);
	vec2 ripple = floor_uv + sin(floor_uv.yx*1.46+t*.68)*1.16;
	float interference = sin(ripple.x*2.4+t*.49)+sin(ripple.y*2.1-t*.55)+sin(dot(ripple,vec2(1.8,-1.3)));
	float glint = exp(-abs(interference)*6.)*smoothstep(.39,.74,p.y);
	base += water*(vec3(.48,.91,1.)*beams*(1.-p.y)+vec3(.48,.9,.84)*glint*.19)*(1.-.68*base);
	vec2 v=(UV-.5)*vec2(1.12,1.);
	base *= 1.-.22*smoothstep(.12,.52,dot(v,v));
	COLOR=vec4(base,1.);
}
