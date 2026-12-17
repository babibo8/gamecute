shader_type spatial;
render_mode cull_disabled;
uniform bool fuzz = false;
uniform bool shiny = false;
varying vec3 local_pos;
void vertex(){
	local_pos=VERTEX;
}
float fibre(vec3 p){
	p=fract(p*vec3(.1031,.1030,.0973));
	p+=dot(p,p.yzx+33.33);
	return fract((p.x+p.y)*p.z);
}
void fragment(){
	vec3 dye=COLOR.rgb;
	float f=pow(clamp(1.-abs(dot(NORMAL,VIEW)),0.,1.),2.);
	if(fuzz && !FRONT_FACING) NORMAL=-NORMAL;
	if(!shiny){
		vec3 p=local_pos;
		// Angle the short down on the cheeks away from the muzzle.
		p.x*=1.+.42*p.y;
		p.x+=.003*sin(65.*p.y+p.x*24.);
		p.z+=.002*sin(91.*p.y-p.z*17.);
		float n=fibre(floor(p*vec3(186.,42.,177.)));
		float tufts=fibre(floor(p*vec3(72.,24.,62.)));
		dye*=.846+.165*n+.105*tufts;
		EMISSION=mix(dye,vec3(1.,.72,.5),.31)*f*(fuzz?.53:.22);
	}
	ALBEDO=dye;
	SPECULAR=shiny?.41:.14;
	ROUGHNESS=shiny?.21:.89;
}
