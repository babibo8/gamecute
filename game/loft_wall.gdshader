shader_type spatial;
render_mode unshaded, cull_disabled;
#include "res://game/detail.gdshaderinc"
uniform sampler2D mural : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D sky : source_color, filter_linear_mipmap, repeat_disable;
uniform float evening = 0.;
uniform float damp = 0.;
uniform float wind = 0.;
uniform float sun = 0.;
uniform float lamps = 1.;
uniform float row = 0.;

// Only the blue glass transmits the outside scene. Keep the arched frame,
// mullions and curtains on top of it, even in the blue moon suite.
void fragment() {
	vec2 p = vec2(UV.x, UV.y * 3. - row);
	vec3 wall = detailed(mural, UV).rgb;
	vec2 pane = (p - vec2(.295, .25)) / vec2(.144, .432);
	float glass = smoothstep(.018, .095, wall.b-wall.r);
	glass *= step(.0,min(pane.x,pane.y))*step(max(pane.x,pane.y),1.);
	vec3 view = texture(sky, vec2(.17,.19)+pane*vec2(.32,.61)).rgb;
	view *= mix(vec3(1.),vec3(.86,.91,1.),damp);
	view += vec3(.45,.148,.047)*evening*smoothstep(.1,.88,pane.y);
	vec2 drops = vec2((pane.x-pane.y*wind*.065)*23.,pane.y*2.9);
	float seed = fract(sin(floor(drops.x)*78.23)*4298.);
	float run = fract(drops.y+seed-TIME*(.23+.65*seed));
	float streak = 1.-smoothstep(.015,.07,abs(fract(drops.x)-.5));
	view += vec3(.51,.64,.82)*damp*streak*smoothstep(.68,.98,run)*step(.38,seed);
	float flicker = .98 + .012*sin(TIME*3.8) + .008*cos(TIME*5.37);
	vec3 shade = mix(vec3(.24,.32,.55),vec3(.89,.87,.86),sun);
	vec3 honey = mix(vec3(1.18,1.03,.94),vec3(1.07,1.04,1.),sun);
	vec3 color = wall * mix(shade, honey*flicker, lamps);
	float bulb = smoothstep(.68,1.,wall.r)*smoothstep(.30,.86,wall.g);
	color += vec3(.74,.38,.09)*bulb*lamps*(1.-sun*.7);
	ALBEDO = mix(color, mix(wall,view,.84)*mix(vec3(.63,.72,1.),vec3(1.2),sun),glass);
}
