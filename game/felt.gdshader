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
// Gradually remove details smaller than one pixel during a pan or zoom.
float grain(float phase){
	return sin(phase)*(1.0-smoothstep(1.5,3.15,fwidth(phase)));
}
void fragment(){
	vec3 p = local_pos;
	vec3 footprint=fwidth(p);
	float pixel=max(footprint.x,max(footprint.y,footprint.z));
	float n=(hash(floor(p*115.))-.5)*(1.-smoothstep(.004,.014,pixel));
	float v=1.0;
	if(texture_type==1){
		float t=p.y+p.z+sin(p.x*2.+p.y*6.)*.025+sin(p.x*.7)*.06;
		t+=.015*sin(p.x*3.1+p.z*9.)+.006*sin(11.*p.x+13.*p.y);
		v=.945+.04*grain(t*22.)+.055*grain(t*43.)+.035*grain(t*86.+sin(p.x*4.))+.07*n;
	}
	if(texture_type==2){
		v=.94+.03*grain(p.x*250.)+.125*n;
		EMISSION = mix(tint.rgb,vec3(1.,.63,.42),.48)*.38*pow(1.-max(dot(NORMAL,VIEW),0.),2.);
	}
	if(texture_type==3) {
		vec2 grid=vec2(p.x,p.y+p.z)*1.65;
		vec2 width=clamp(fwidth(grid)*3.14,vec2(.001),vec2(1.));
		vec2 tiles=smoothstep(-width,width,-sin(grid*6.283185));
		v=1.-.18*(tiles.x+tiles.y)+.11*n;
	}
	ALBEDO=tint.rgb*v;
	ROUGHNESS=.87;
	SPECULAR=.21;
	if(texture_type==4) EMISSION=tint.rgb*1.6;
}
