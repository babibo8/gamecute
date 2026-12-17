shader_type spatial;
uniform vec4 water: source_color;
varying vec3 local_pos;
void vertex(){
	local_pos=VERTEX;
}
void fragment(){
	vec3 p=normalize(local_pos);
	float rim=1.0-max(dot(NORMAL,VIEW),0.0);
	float swirl=sin(p.y*27.+2.4*sin(6.*p.x)+p.z*3.);
	float pattern=smoothstep(.8,1.,swirl)*.059;
	float soft=smoothstep(-.86,.97,p.y)*.18;
	ALBEDO=mix(water.rgb*vec3(.63,.74,.96),vec3(.85,.93,1.),soft+pattern);
	EMISSION=water.rgb*.085+vec3(.16,.28,.36)*pow(rim,2.0);
	ROUGHNESS=.56;
	SPECULAR=.23;
}
