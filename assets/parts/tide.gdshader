shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
varying vec3 world_p;
void vertex() { world_p=(MODEL_MATRIX*vec4(VERTEX,1)).xyz; }
void fragment() {
	vec2 p=world_p.xz;
	float s=sin(p.y*8.6+p.x*.72+sin(p.x*3.1)*.8)*.45 + sin(p.y*17.2+p.x*2.7)*.34+sin(p.x*10.0-p.y*8.0)*.21;
	float fleck = smoothstep(.60,.9,s)*(.32+.68*max(0.0,sin(p.x*1.4+p.y*.63)));
	ALBEDO=mix(vec3(.085,.20,.205),vec3(.39,.55,.49),fleck*.42);
	ROUGHNESS=.72;
	SPECULAR=.24;
}
