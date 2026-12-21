shader_type canvas_item;
#include "res://game/detail.gdshaderinc"

uniform sampler2D panorama : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 left_pane;
uniform vec4 right_pane;
uniform vec4 outdoors;
varying vec4 tint;
void vertex() {
	tint = COLOR;
}
// The single exterior border is kept intact. Blend in a warped sample
// of the open ground so that the larger fields retain fine texture.
vec4 terrain(sampler2D tex, vec2 uv, float side) {
	vec2 p = uv * side;
	vec2 warp = sin(p.yx * vec2(9.0, 6.1) + p * 2.3) * 0.055
	          + sin(p * vec2(4.5, 8.2) + p.yx * 3.1) * 0.036;
	vec2 field = 0.5 + 0.265 * sin((p + warp) * vec2(3.73, 2.97));
	// Each outer corner is a 1:1 sample. Mirror just the long strips
	// between corners, blending them into the open textured interior.
	vec2 edge = min(p, side - p);
	vec2 pad = vec2(0.17, 0.19);
	vec2 t = (p-pad)*(side*2.0-1.0)/(side-2.0*pad);
	vec2 band = pad+(1.0-2.0*pad)*(1.0-abs(mod(t,2.0)-1.0));
	vec2 corner = mix(p, 1.0-side+p, step(vec2(0.5),uv));
	vec2 border = mix(corner,band,step(pad,edge));
	vec2 blend = smoothstep(pad * 0.67,pad * 1.67,edge);
	vec4 ground = detailed(tex, field);
	vec4 wide = detailed(tex, border);
	vec4 haze = detailed(tex, 0.18 + uv*0.64);
	return mix(wide,mix(haze,ground,0.55), blend.x*blend.y);
}

void fragment() {
	// Preserve Godot's native text and shape rendering.
	if (UV.x < -2.5) {
		vec2 p = UV + vec2(4.,0.);
		vec4 counter = detailed(TEXTURE, p);
		vec4 bounds = p.x < .5 ? left_pane : right_pane;
		vec2 win = (p-bounds.xy)/max(vec2(.001),bounds.zw-bounds.xy);
		float glass = smoothstep(.005,.105,counter.b-counter.r);
		glass *= smoothstep(.0,.06,min(min(win.x,win.y),min(1.-win.x,1.-win.y)));
		vec3 view = texture(panorama,vec2(.06,.07)+p*vec2(.86,.87)).rgb;
		view *= mix(vec3(.43,.5,.76),vec3(1.),outdoors.x);
		view += outdoors.y*vec3(.38,.146,.054);
		float seed = fract(sin(floor(win.x*22.))*44.678);
		float drop = smoothstep(.7,1.,fract(win.y*2.+seed-TIME*(.51+.6*seed)));
		drop *= 1.-smoothstep(.01,.09,abs(fract((win.x-win.y*.056*outdoors.w)*22.)-.5));
		view = view*mix(vec3(1.),vec3(.74,.81,.95),outdoors.z)+vec3(drop*outdoors.z*.36);
		COLOR = vec4(mix(counter.rgb*tint.rgb,view,.86*glass),1.);
	} else if (UV.x >= 8.0 && UV.y >= 4.0) {
		float side = floor(UV.x * 0.25);
		COLOR = terrain(TEXTURE, UV - vec2(4.0 * side, 4.0), side) * tint;
	} else if (textureQueryLevels(TEXTURE) > 1) {
		COLOR = detailed(TEXTURE, UV) * tint;
	}
}
