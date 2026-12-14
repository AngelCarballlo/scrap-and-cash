shader_type spatial;
render_mode cull_disabled,unshaded;
uniform float span;
void fragment(){
	vec2 p = UV*vec2(span,1.42)*3.9;
	vec2 line = abs(fract(vec2(p.x+p.y,p.x-p.y))-.5);
	float strand = 1.-smoothstep(.028,.075+min(.15,fwidth(p.x)*.15),min(line.x,line.y));
	ALBEDO = mix(vec3(.16,.24,.31),vec3(.69,.78,.8),step(line.y,line.x));
	ALPHA = strand*.75;
}
