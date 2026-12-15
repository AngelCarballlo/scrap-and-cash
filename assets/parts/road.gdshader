shader_type spatial;
render_mode cull_disabled;
varying vec2 p;
void vertex(){p=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;}
void fragment(){
	float edge=abs(UV.x*2.-1.);
	float wear=fract(sin(dot(floor(p*9.),vec2(12.98,78.233)))*4375.5);
	float rut=smoothstep(.28,.39,edge)*(1.-smoothstep(.5,.63,edge));
	vec3 road=mix(vec3(.18,.17,.145),vec3(.38,.275,.177),smoothstep(.12,.85,edge));
	if(p.x>26. && p.y> -29.) road=vec3(.142,.19,.235);
	if(p.y< -43.) road=vec3(.47,.263,.137);
	road*=.91+.08*wear-.22*rut;
	float line=1.-smoothstep(.013,.034,abs(edge-.79));
	float centre=(1.-smoothstep(.015,.043,edge))*step(.55,fract(UV.y*.37));
	road=mix(road,vec3(.93,.65,.25),max(line,centre)*(.52+.48*wear));
	ALBEDO=road;
	ROUGHNESS=.89;
}
