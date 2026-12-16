shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform sampler2D roads : filter_linear, repeat_disable;
uniform sampler2D shore_rock : hint_default_white, filter_linear, repeat_disable;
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
	vec2 q=vec2(dot(p,vec2(.8,.6)),dot(p,vec2(-.6,.8)));
	float broad=noise(q*.21);
	float patches=noise(q*.78+vec2(5.8,2.1));
	float grit=noise(q*3.1);
	float grain=noise(q*7.8);
	float detail=1.-smoothstep(.38,1.15,length(fwidth(q*7.8)));
	float chips=(grain-.5)*detail;
	float gritline=.61*broad+.39*patches;
	// Loose fill runs out into the grass. The grass creeps back into the
	// stockpile margins in clumps, rather than forming an oval round the yard.
	float yard=length((p-vec2(-.8,7.3))*vec2(.69,1.));
	float edge=yard+(gritline-.5)*7.4+(grit-.5)*1.3+chips*.36;
	float verge=smoothstep(8.62,9.52,edge);
	float moss=smoothstep(.35,.62,broad+.16*(grit-.5));
	vec3 meadow=mix(vec3(.131,.218,.106),vec3(.276,.362,.137),moss);
	meadow*=.85+.22*smoothstep(.28,.61,patches+.12*chips);
	vec3 ground=mix(vec3(.278,.191,.129),vec3(.389,.289,.199),gritline);
	ground*=.92+.11*smoothstep(.22,.6,patches+.23*grit);
	ground=mix(ground,vec3(.316,.300,.154),smoothstep(7.5,9.3,edge)*.6);
	ground=mix(ground,meadow,verge);

	// Haulage bed: windlass to the northern salvage shed. Rubble darkens
	// underneath the sleepers, scattered cinders give way to damp turf.
	if (p.x < -2. && p.y < -.5) {
		vec2 winch=p-vec2(-15.,-4.);
		vec2 span=vec2(7.7,-2.7);
		float t=clamp(dot(winch,span)/dot(span,span),0.,1.);
		float rail=length(winch-t*span);
		vec2 bed=max(abs(winch)-vec2(.55,1.34),vec2(0.));
		vec2 shed=max(abs(winch-span)-vec2(1.59,1.52),vec2(0.));
		float dust=min(min(length(bed),length(shed)),rail-.61);
		dust+=(patches-.5)*.8+(grit-.5)*.45+chips*.18;
		vec3 clinker=mix(vec3(.134,.082,.054),vec3(.317,.199,.122),gritline);
		clinker*=.75+.42*grit+.18*chips;
		clinker*=.83+.25*smoothstep(.35,1.31,rail);
		ground=mix(ground,clinker,1.-smoothstep(.17,1.41,dust));
	}

	// The loading skip once slid in from the right, leaving twin drags
	// along the grass, not another road to drive into.
	if (p.x < -16. && p.y > 11.) {
		vec2 local=p-vec2(-21.,15.);
		float pad=length(max(abs(local)-vec2(1.34,1.28),vec2(0.)));
		float dirt=1.-smoothstep(.06,1.08,pad+.53*(patches-.5)+.22*(grit-.5));
		float grooves=1.-smoothstep(.05,.2,abs(abs(local.y-.13*local.x)-.83));
		grooves*=smoothstep(1.2,1.45,local.x)*(1.-smoothstep(1.7,3.8,local.x))*patches;
		ground=mix(ground,vec3(.317,.194,.121)*(.72+.6*grit),max(dirt,grooves));
		ground*=1.-grooves*.36;
	}

	// One distance channel for the entire track network: no raised strips,
	// stacked corners or textures chosen by order of construction.
	float d=texture(roads,(p+vec2(80.,86.)+.0625)/vec2(160.,112.)).r*2.2;
	float shoulder=d+(patches-.5)*.51+(grit-.5)*.36+chips*.19;
	float road=1.-smoothstep(1.25,1.66,shoulder);
	float loose=smoothstep(1.1,1.48,shoulder)*(1.-smoothstep(1.55,1.98,shoulder));
	float shift=(patches-.5)*.12+(grit-.5)*.045+chips*.025;
	float line=abs(d-.665+shift);
	float rut=1.-smoothstep(.061,.18,line);
	float scuff=1.-smoothstep(.16,.42,line);
	float breaks=smoothstep(.29,.64,.65*patches+.35*grit);
	// Wheels turn freely on the aprons and cross one another at the forks.
	// Erase the paired strokes there or the distance field draws little U-turns.
	vec2 hub=vec2(p.x,p.y-clamp(p.y,-5.,-1.));
	vec2 apron=vec2(p.x-clamp(p.x,9.3,12.9),p.y-3.5);
	vec2 yard_turn=vec2(p.x,p.y-clamp(p.y,3.,8.7));
	vec2 fork=vec2(p.x-20.,p.y-clamp(p.y,16.3,19.5));
	vec2 ramp=vec2(p.x-9.2,p.y-clamp(p.y,16.9,19.8));
	vec2 old_coast=p-vec2(16.1,13.7);
	vec2 west=p-vec2(-20.1,-1.34);
	vec2 ends=p-vec2(-18.,17.);
	float turn=min(min(dot(hub,hub),dot(apron,apron)),min(dot(fork,fork),dot(ramp,ramp)));
	turn=min(turn,min(dot(yard_turn,yard_turn),dot(west,west)));
	turn=min(turn,min(dot(ends,ends),dot(old_coast,old_coast)));
	float age=(.13+.87*breaks)*smoothstep(1.3,6.6,turn+patches-.5);
	age*=smoothstep(.85,2.4,length(p-vec2(22.,19.)));
	vec3 track=mix(vec3(.457,.342,.237),vec3(.549,.441,.332),gritline);
	track*=.97+.1*grit;
	track+=vec3(.05,.037,.023)*scuff*age;
	track=mix(track,vec3(.305,.228,.158),rut*age*.58);
	// A worn tyre exposes dark ballast, sheltered banks catch loose pale chips.
	// Concrete dust and leached rust spread out along the working apron.
	float dock=length(vec2(p.x-clamp(p.x,-14.5,-.4),p.y-6.46));
	float worn=1.-smoothstep(.45,2.8,dock+(gritline-.5)*1.8);
	track=mix(track,vec3(.378,.297,.226)+.074*(gritline-.5),worn);
	vec3 color=mix(ground,track,road);
	color*=1.-loose*.19;
	float fleck=smoothstep(.68,.77,.57*grit+.43*grain)*detail;
	color+=vec3(.134,.127,.106)*fleck*(.23+loose+.36*verge);
	color*=.987+.109*chips;
	// Same shoreline as the water, feathered into the walking plane.
	float coast=texture(shore_rock,(p+vec2(92.125,96.125))/vec2(184.,141.)).r*16.;
	float scarp=(1.-smoothstep(.06,.91+patches*.52,coast+(patches-.5)*.86))*(1.-road*.88);
	color=mix(color,vec3(.302,.318,.24)*(.69+.38*patches),scarp*.73);
	ALBEDO=color;
	// Optical relief only: feet, tyres, dropped parts and interactables
	// stay on the exact same plane as the original yard.
	float relief=.025*patches+.016*grit+.009*chips-.019*rut*age+.012*fleck;
	vec3 raised=VERTEX+NORMAL*relief;
	vec3 face=cross(dFdx(raised),dFdy(raised));
	if (dot(face,face)>.00000001) {
		NORMAL=normalize(face)*sign(dot(face,NORMAL));
	}
	ROUGHNESS=.96-.23*rut*age;
	SPECULAR=.18;
}
