shader_type spatial;
render_mode cull_disabled;
uniform vec4 crossarm;
uniform vec4 spur;
uniform float time;
uniform float drained;
varying vec2 world;
float rand2(vec2 p) {
	vec3 v=fract(p.xyx*vec3(.1031,.103,.0973));
	v+=dot(v,v.yzx+33.33);
	return fract((v.x+v.y)*v.z);
}
float soil(vec2 p){
	vec2 i=floor(p),f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(rand2(i),rand2(i+vec2(1,0)),f.x),
		mix(rand2(i+vec2(0,1)),rand2(i+vec2(1)),f.x),f.y);
}
float bank(vec2 p,vec4 rect){
	vec2 d=abs(p-rect.xy)-rect.zw;
	return length(max(d,vec2(0.)))+min(max(d.x,d.y),0.);
}
void vertex(){world=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;}
void fragment(){
	vec2 p=world;
	float d=min(bank(p,crossarm),bank(p,spur));
	float scum=soil(p*2.35);
	float sand=soil(p*16.);
	float edge=d+.59*(scum-.44)+.12*(sand-.52);
	if(edge>.18){discard;}
	// Wheel ruts blend into the existing soft track at the southern edge.
	bool south=(p.y>crossarm.y+crossarm.w);
	vec2 local=south ? (p-spur.xy) : (p-crossarm.xy).yx;
	float rut=1.-smoothstep(.056,.2,abs(abs(local.x+.08*(scum-.5))-.62));
	// Two interrupted expansion cuts at the drain mouths, not a tiling grid.
	float gap=south ? p.y+3.99 : p.x+46.87;
	float seam=(1.-smoothstep(.012,.05,abs(gap+.12*(scum-.5))))*smoothstep(.16,.62,sand);
	float chip=step(.73,scum)*smoothstep(-.49,-.18,d);
	vec3 clay=mix(vec3(.092,.065,.037),vec3(.21,.149,.063),.72*scum+.28*sand);
	vec3 paving=mix(vec3(.208,.223,.181),vec3(.401,.431,.355),.66*scum+.34*sand);
	paving*=1.-seam*.23-rut*.21;
	paving=mix(paving,clay,clamp(chip+.64*smoothstep(-.43,-.14,edge),0.,1.));
	float salt=sin(15.*p.y+3.*p.x+sin(9.*p.x+time*1.6)+.86*time+5.1*scum);
	float ring=sin(23.*length(vec2(p.x+47.39,p.y+7.86))-3.2*time+scum*4.);
	float ripples=smoothstep(.73,.97,salt)*smoothstep(.35,.8,scum)+.32*smoothstep(.56,.91,ring)*smoothstep(.3,.72,scum);
	vec3 puddle=mix(vec3(.172,.222,.098),vec3(.356,.448,.219),.73*scum+.12*salt+.1*soil(p*.77));
	puddle*=1.-.24*rut;
	puddle+=vec3(.29,.335,.16)*(ripples*.54+.24*smoothstep(-.38,-.16,edge));
	// First expose the high spots, then drain the ruts into the two grates.
	float wet=1.-smoothstep(.29,.69,drained*1.57+.21*scum-.18*rut+.40*edge);
	vec3 exposed=mix(paving,puddle,wet);
	ALBEDO=mix(exposed,clay,.46*smoothstep(-.19,.05,edge));
	ALPHA=(1.-.18*wet)*(1.-smoothstep(-.33,.18,edge));
	ROUGHNESS=mix(.93,.36,wet);
	SPECULAR=.26;
}
