shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform vec4 base : source_color = vec4(.32,.33,.31,1);
uniform float wetness = .2;
varying vec3 world_p;
float hash(vec2 p) { return fract(sin(dot(mod(p,163.7),vec2(23.51,96.37))) * 4937.4); }
float noise(vec2 p) {
	vec2 i=floor(p), f=fract(p);
	f=f*f*(3.0-2.0*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);
}
void vertex() { world_p=(MODEL_MATRIX*vec4(VERTEX,1)).xyz; }
void fragment() {
	vec2 p=world_p.xz;
	float grain=noise(p*24.0);
	float veins=noise(p*vec2(2.4,.74)+noise(p*6.0)*.62);
	float damp=smoothstep(.57,.84,noise(p*.91))*wetness;
	float aggregate=.82+.17*veins+.13*grain+.11*noise(p*1.1);
	ALBEDO=base.rgb*aggregate*(1.0-damp*.33);
	ROUGHNESS=mix(.96,.43,damp);
	SPECULAR=.30;
}
