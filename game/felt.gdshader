shader_type spatial;
uniform vec4 tint: source_color;
uniform int texture_type;
varying vec3 local_pos;
void vertex() {
	local_pos = VERTEX;
}
float hash(vec3 p){
	p = fract(p*.1031);
	p += dot(p,p.yzx+33.33);
	return fract((p.x+p.y)*p.z);
}
void fragment(){
	vec3 p = local_pos;
	float n=hash(floor(p*115.));
	float v=1.0;
	if(texture_type==1){
		float t=p.y+p.z+sin(p.x*2.+p.y*6.)*.025+sin(p.x*.7)*.06;
		v = .95+.05*sin(t*43.)+.055*sin(t*86.+sin(p.x*4.))+.07*(n-.5);
	}
	if(texture_type==2){
		v=.94+.03*sin(p.x*250.)+.125*(n-.5);
		EMISSION = mix(tint.rgb,vec3(1.,.63,.42),.48)*.38*pow(1.-max(dot(NORMAL,VIEW),0.),2.);
	}
	if(texture_type==3) {
		vec2 tiles=step(vec2(.5),fract(vec2(p.x,p.y+p.z)*1.65));
		v=1.-.18*(tiles.x+tiles.y)+.11*(n-.5);
	}
	ALBEDO=tint.rgb*v;
	ROUGHNESS=.87;
	SPECULAR=.21;
	if(texture_type==4) EMISSION=tint.rgb*1.6;
}
