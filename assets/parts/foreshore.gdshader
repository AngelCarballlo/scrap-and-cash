shader_type spatial;
render_mode cull_disabled, diffuse_burley;

uniform float tide = 0.0;
varying vec2 ground;

float hash(vec2 p) {
	vec3 v = fract(p.xyx * vec3(.1031, .103, .0973));
	v += dot(v, v.yzx + 33.33);
	return fract((v.x + v.y) * v.z);
}

float noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	f = f*f*(3.0-2.0*f);
	return mix(mix(hash(cell),hash(cell+vec2(1,0)),f.x),
	           mix(hash(cell+vec2(0,1)),hash(cell+1.0),f.x),f.y);
}

// One surface per island. UV.x is a bend weight, UV.y marks standing water.
// Only the reed tips move; the roots and the entire walking plane stay put.
void vertex() {
	ground = VERTEX.xz;
	if (UV.x > .0) {
		VERTEX.x += UV.x*(sin(tide*1.5+ground.y+ground.x*.7)*.075
					     +sin(tide*2.7+ground.y*2.1)*.025);
	}
}

void fragment() {
	vec2 p = ground.xy;
	float mottled = noise(p*.23)*.27 + noise(p*.82)*.14 + noise(p*3.2)*.08;
	float grain = noise(p*12.3)*.10*(1.-smoothstep(.34,1.35,length(fwidth(p*12.3))));
	vec3 base = OUTPUT_IS_SRGB ? COLOR.rgb : pow(COLOR.rgb,vec3(2.2));
	ALBEDO = base*(.54+mottled+grain);
	ROUGHNESS = .91;
	SPECULAR = .17;
	if (UV.y>.5) {
		float tidelet = sin(8.7*p.y+sin(p.x*1.2)-tide*.92+2.6*mottled);
		float shine = smoothstep(1.69,1.96,tidelet+sin(2.7*p.x+.8*p.y+tide*.62));
		ALBEDO = mix(ALBEDO,vec3(1.,.98,.83),.04*tidelet+.43*shine);
		ROUGHNESS = .43;
		SPECULAR = .35;
	}
}
