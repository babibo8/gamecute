shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never;
uniform float sunlight = 0.0;
uniform float evening = 0.0;
uniform float azimuth = 0.0;
uniform float damp = 0.0;
uniform float phase = 0.0;

// A projected arched window on the floor and rug. Crossbars turn with
// the projection, softening as they get farther from the window.
void fragment() {
	float y = UV.y;
	float x = (UV.x-.5)*3.6 + azimuth*y*.74;
	float blur = .017+.073*y;
	float arch = 1.-smoothstep(.77-blur,.77+blur,length(vec2(x,max(0.,y-.35)*1.18)));
	float crossbar = smoothstep(.009,.013+blur,abs(x))*smoothstep(.008,.011+blur,abs(y-.49));
	float strength = arch*crossbar*smoothstep(.01,.16,y)*(1.-smoothstep(.69,.99,y));
	float shade = .91+.045*cos(x*9.+TIME*1.7+phase)+.04*sin(y*18.-TIME*1.9+phase);
	vec3 light = mix(vec3(.46,.59,1.),vec3(1.,.86,.54),sunlight);
	ALBEDO = mix(light,vec3(1.,.45,.14),evening);
	ALPHA = strength*shade*(.038+.096*sunlight+.15*evening)*(1.-.78*damp);
}
