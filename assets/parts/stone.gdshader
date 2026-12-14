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
	// Cast slabs with a narrow lit lip, chipped joints and a darker rail bed.
	vec2 grid = vec2(p.x-1.6,p.y-.32)/3.2;
	vec2 edge = fract(grid);
	vec2 gap = min(edge,1.-edge)*3.2;
	float dist = min(gap.x,gap.y);
	float chip = noise(p*9.);
	float joint = 1.-smoothstep(.006,.032,dist-.018*chip);
	float lip = 1.-smoothstep(.003,.014,abs(min(edge.x,edge.y)-.016));
	float paint = floor(noise(p*vec2(1.5,3.8)+chip*.35)*4.)*.013;
	float slab = .91+.09*hash(floor(grid))+paint;
	vec3 stone = base.rgb*(slab-.21*joint+.075*lip);
	float track = 1.-smoothstep(.87,1.06,abs(p.x-.05)+chip*.09);
	track *= smoothstep(-42.,-41.,p.y)*(1.-smoothstep(12.,12.45,p.y));
	stone *= 1.-track*(.38-.12*chip);
	float rain = wetness*smoothstep(.69,.89,noise(p*vec2(.65,1.5))+.06*chip);
	ALBEDO = mix(stone,stone*vec3(.67,.89,1.06),rain);
	ROUGHNESS = .92-.6*rain;
	SPECULAR = .22;
}
