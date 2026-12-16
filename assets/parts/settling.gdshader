shader_type spatial;
render_mode unshaded, cull_disabled;
uniform float flow;
uniform float clear_level;
uniform int surface; // receiving channel, basket, overflow, inspection pipe
varying vec3 local;
void vertex() { local=VERTEX; }
void fragment(){
	vec2 p=local.xz;
	if(surface>1){p=local.xy*vec2(1.,1.4);}
	float t=flow;
	if(surface==2){p.y+=1.8*t;}
	if(surface==3){p.x+=1.6*t;}
	p+=vec2(.11*cos(1.6*p.y+.4*t),.12*sin(2.95*p.x-.52*t));
	float a=sin(p.x*7.+t*1.6+cos(p.y*8.-t*.6));
	float b=sin(p.y*11.-t*1.7+a*2.+sin(p.x*5.-t));
	float vein=smoothstep(.55,1.,b)*smoothstep(-.4,.95,a);
	vec3 deep=vec3(.008,.075,.105);
	vec3 lake=vec3(.025,.44,.54);
	vec3 pale=vec3(.31,.98,.90);
	float silt=1.-clear_level;
	if(surface==0){
		vec2 delta=p-vec2(-3.15,4.24);
		float plume=length(vec2(delta.x+.14*b,(delta.y-.52)*.64));
		silt*=1.-smoothstep(.2,2.1,plume+.15*a);
		vein+=.64*smoothstep(.72,1.,cos(20.*length(delta)-6.*t+a))*(1.-smoothstep(.25,1.3,length(delta)));
	}
	if(surface==1){
		vein+=.54*smoothstep(.82,1.,cos(18.*length(p)-5.*t+a));
	}
	if(surface==2){vein+=.55*smoothstep(.6,.9,sin(p.x*22.+b*.4));}
	deep=mix(deep,vec3(.078,.156,.014),silt);
	lake=mix(lake,vec3(.41,.64,.029),silt);
	pale=mix(pale,vec3(.94,1.,.33),silt);
	vec3 tint=mix(deep,lake,.51+.11*b+.14*a);
	if(surface==3){
		float gloss=smoothstep(.5,.84,NORMAL.y);
		tint+=vec3(.14,.28,.31)*gloss;
	}
	tint=mix(tint,pale,min(1.,vein*.71));
	if(surface==0){
		float falloff=(1.-smoothstep(.0,4.2,abs(p.x)))*(1.-smoothstep(3.,7.6,abs(p.y)));
		float bay=1.-smoothstep(1.,3.05,length((p-vec2(-3.15,4.4))*vec2(.7,1.5)));
		tint=mix(vec3(.029,.065,.096),tint,max(bay*.73,falloff*.62));
	}
	ALBEDO=tint;
}
