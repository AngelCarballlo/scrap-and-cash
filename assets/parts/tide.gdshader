shader_type spatial;
uniform float tide = 0.;
render_mode specular_disabled;
varying vec3 world_p;
void vertex() { world_p=(MODEL_MATRIX*vec4(VERTEX,1)).xyz; }

void fragment() {
	vec2 p = world_p.xz;
	float coast = max(abs(p.x)-14.55, max(p.y-13.2, -43.0-p.y));
	float wave = sin(5.3*p.y+tide*.74+sin(p.x*2.7)+sin(p.y*2.0)*.5);
	float ripple = sin(14.0*p.y-tide*.89+2.0*wave+p.x*1.6);
	float depth = smoothstep(.1,4.0,coast+.22*wave);
	vec3 water = mix(vec3(.08,.47,.49),vec3(.06,.23,.31),depth);
	float light = ripple+.6*sin(4.0*p.x+p.y)+.35*wave;
	water += .027*floor(light*1.6);
	float wash = coast+.065*wave+.038*ripple;
	water *= mix(.48,1.,smoothstep(.0,.42,wash));
	float foam = 1.-smoothstep(.025,.07,abs(wash-.28));
	float glints = smoothstep(1.48,1.66,light);
	ALBEDO = mix(water,vec3(.75,.99,.91),max(foam*.8,glints*.46));
}
