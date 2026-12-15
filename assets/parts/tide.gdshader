shader_type spatial;
uniform float tide = 0.;
uniform sampler2D shore : filter_linear, repeat_disable;
render_mode specular_disabled;
varying vec3 world_p;
void vertex() { world_p=(MODEL_MATRIX*vec4(VERTEX,1)).xyz; }

void fragment() {
	vec2 p = world_p.xz;
	float coast = 4.0*texture(shore,((p+vec2(70.,76.))*4.+.5)/vec2(560.,400.)).r;
	float wave = sin(5.3*p.y+tide*.74+sin(p.x*2.7)+sin(p.y*2.0)*.5);
	float ripple = sin(14.0*p.y-tide*.89+2.0*wave+p.x*1.6);
	float depth = smoothstep(.1,4.0,coast+.22*wave);
	vec3 water = mix(vec3(.08,.47,.49),vec3(.06,.23,.31),depth);
	float light = ripple+.6*sin(4.0*p.x+p.y)+.35*wave;
	water += .027*floor(light*1.6);
	float wash = coast+.065*wave+.038*ripple;
	water *= mix(.48,1.,smoothstep(.0,.42,wash));
	float foam = 1.-smoothstep(.035,.13,abs(wash-1.42));
	float glints = smoothstep(1.48,1.66,light);
	ALBEDO = mix(water,vec3(.75,.99,.91),max(foam*.8,glints*.46));
}
