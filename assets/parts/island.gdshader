shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform int district;
uniform sampler2D roads : filter_linear, repeat_disable;
varying vec2 point;

float hash(vec2 p) {
	vec3 v=fract(p.xyx*vec3(.1031,.103,.0973));
	v+=dot(v,v.yzx+33.33);
	return fract((v.x+v.y)*v.z);
}
float noise(vec2 p) {
	vec2 i=floor(p), f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+1.),f.x),f.y);
}
void vertex(){point=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;}
void fragment(){
	vec2 p=point;
	float stain=noise(p*.48);
	float grit=noise(p*9.);
	float clouds=noise(.16*p+stain*.36);
	float bands=floor(6.*clouds)*.16667;
	float rim=1.-smoothstep(.0,.08,min(min(fract(p.x*.4),fract(-p.x*.4)),min(fract(p.y*.4),fract(-p.y*.4))));
	float wet=0.;
	vec3 c;
	if(district==0){
		vec3 sand=mix(vec3(.43,.245,.12),vec3(.68,.46,.24),bands);
		vec3 cement=vec3(.52,.46,.37)*(.86+.14*hash(floor(p*.4))-.27*rim);
		c=mix(sand,cement,smoothstep(.34,.43,clouds+.15*grit));
		wet=smoothstep(.76,.81,stain+.09*grit)*.45;
	}else if(district==1){
		c=mix(vec3(.135,.095,.044),vec3(.32,.33,.13),bands);
		wet=smoothstep(.49,.54,clouds+stain*.12);
		c=mix(c,mix(vec3(.038,.175,.146),vec3(.22,.38,.16),stain),wet);
		c+=vec3(.16,.18,.065)*(1.-smoothstep(.0,.019,abs(clouds+.12*stain-.52)));
	}else if(district==2){
		vec2 panel=fract(p*.4);
		c=mix(vec3(.105,.156,.207),vec3(.25,.32,.38),hash(floor(p*.4)));
		c*=1.-rim*.49;
		c+=.17*(1.-smoothstep(.012,.024,length(abs(panel-.5)-.43)));
		wet=.37*stain;
	}else if(district==3){
		float seam=1.-smoothstep(.01,.048,abs(fract(p.x*1.72)-.5));
		c=mix(vec3(.115,.19,.207),vec3(.49,.34,.19),bands)-.044*seam;
		wet=.7*stain;
	}else{
		float strata=floor(noise(p*vec2(.13,.41)+stain*.36)*6.)/6.;
		c=mix(vec3(.22,.114,.133),vec3(.65,.27,.11),strata);
		c+=.06*step(.76,grit);
	}
	vec2 route=texture(roads,(p+vec2(70.,76.)+.0625)/vec2(140.,100.)).rg;
	float d=route.r*2.2;
	float feather=1.-smoothstep(1.64,1.86,d+(grit-.5)*.11);
	float wheel=smoothstep(.19,.31,d)*(1.-smoothstep(.72,.93,d));
	vec3 track;
	if (district==0) {
		track=mix(vec3(.13,.135,.12),vec3(.29,.29,.25),stain);
		track=mix(track,vec3(.83,.61,.29),.72*step(.76,route.g)*(1.-smoothstep(.042,.083,d)));
	} else if (district==1) {
		track=mix(vec3(.20,.146,.067),vec3(.43,.34,.18),stain);
		track=mix(track,vec3(.085,.116,.073),wheel*wet);
	} else if (district==2) {
		vec2 grate=fract(p*vec2(8.,3.));
		track=vec3(.29,.38,.43)-.15*step(.76,grate.x)*step(.19,grate.y);
		float stripe=step(.51,fract((p.x+p.y)*1.8));
		track=mix(track,mix(vec3(.095,.12,.13),vec3(.83,.57,.17),stripe),smoothstep(1.4,1.49,d));
	} else if (district==3) {
		vec2 block=vec2(p.x+step(.5,fract(p.y*.77))*.54,p.y)*vec2(.93,1.54);
		vec2 joints=abs(fract(block)-.5);
		track=mix(vec3(.29,.32,.32),vec3(.42,.435,.42),hash(floor(block)));
		track*=1.-.39*smoothstep(.42,.49,max(joints.x,joints.y));
	} else {
		track=mix(vec3(.40,.23,.15),vec3(.59,.38,.23),stain)-.077*wheel;
		track+=.16*step(.78,grit)*step(.7,abs(sin(p.x*13.+p.y*9.)));
	}
	c=mix(c,track,feather);
	ALBEDO=c*(.89+.15*grit+.08*stain-.24*wet);
	ROUGHNESS=.95-.55*wet;
	SPECULAR=.26;
}
