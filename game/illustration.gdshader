shader_type canvas_item;
#include "res://game/detail.gdshaderinc"

varying vec4 tint;
void vertex() {
	tint = COLOR;
}
void fragment() {
	// Preserve Godot's native text and shape rendering.
	if (textureQueryLevels(TEXTURE) > 1) {
		COLOR = detailed(TEXTURE, UV) * tint;
	}
}
