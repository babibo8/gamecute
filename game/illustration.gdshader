shader_type canvas_item;
#include "res://game/detail.gdshaderinc"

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
	if (UV.x >= 8.0 && UV.y >= 4.0) {
		float side = floor(UV.x * 0.25);
		COLOR = terrain(TEXTURE, UV - vec2(4.0 * side, 4.0), side);
	} else if (textureQueryLevels(TEXTURE) > 1) {
		COLOR = detailed(TEXTURE, UV) * tint;
	}
}
