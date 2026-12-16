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
	vec2 q=vec2(dot(p,vec2(.8,.6)),dot(p,vec2(-.6,.8)));
	float broad=noise(q*.17);
	float patches=noise(q*.62+vec2(5.8,2.1));
	float grain=noise(q*7.8);
	// Soften the small aggregate at distance rather than letting it shimmer.
	float detail=1.-smoothstep(.38,1.15,length(fwidth(q*7.8)));
	float aggregate=(grain-.5)*detail;
	float mottled=.67*broad+.33*patches;
	float damp=0.;
	float paint=0.;
	vec3 soil;
	vec3 track;
	if(district==0){
		// The loading yard stays dusty; the outskirts become coastal grassland.
		float yard=1.-smoothstep(8.7,14.4,length((p-vec2(-.8,7.2))*vec2(.72,1.)));
		vec3 grit_yard=mix(vec3(.285,.224,.151),vec3(.398,.318,.218),mottled);
		vec3 meadow=mix(vec3(.135,.224,.10),vec3(.293,.369,.156),mottled);
		float bare=smoothstep(.57,.84,patches+.10*broad);
		soil=mix(mix(meadow,grit_yard,bare*.47),grit_yard,yard);
		track=mix(vec3(.447,.340,.204),vec3(.252,.237,.190),yard);
		track*=.88+.20*patches;
	}else if(district==1){
		// Moss follows wetter patches; the track is the same earth packed down.
		float moss=smoothstep(.35,.68,mottled);
		damp=smoothstep(.48,.83,.58*patches+.42*broad);
		soil=mix(vec3(.192,.136,.083),vec3(.246,.328,.142),moss);
		soil=mix(soil,vec3(.087,.131,.090),damp*.41);
		track=mix(vec3(.265,.194,.117),vec3(.364,.287,.164),patches);
	}else if(district==2){
		// Weathered concrete and coal dust, no repeating tile seams.
		soil=mix(vec3(.176,.206,.225),vec3(.317,.349,.351),mottled);
		track=mix(vec3(.151,.181,.196),vec3(.242,.279,.282),patches);
		damp=smoothstep(.56,.85,mottled)*.52;
		paint=.64;
	}else if(district==3){
		// Salt-darkened sand and old iron by the shipyard.
		damp=smoothstep(.34,.75,mottled);
		soil=mix(vec3(.340,.250,.169),vec3(.152,.192,.197),damp*.68);
		track=mix(vec3(.217,.249,.240),vec3(.315,.308,.249),patches);
	}else{
		// Dry mineral grit, with a warmer iron-rich trail.
		soil=mix(vec3(.281,.170,.120),vec3(.439,.273,.159),mottled);
		soil=mix(soil,vec3(.233,.276,.134),smoothstep(.50,.73,broad+.12*patches)*.59);
		track=mix(vec3(.380,.257,.142),vec3(.493,.346,.204),patches);
	}

	vec3 route=texture(roads,(p+vec2(80.,86.)+.0625)/vec2(160.,112.)).rgb;
	float d=route.r*2.2;
	float shoulder=d+(patches-.5)*.49+(grain-.5)*.15*detail;
	float road=1.-smoothstep(1.05,1.93,shoulder);
	float rut=smoothstep(.31,.60,d)*(1.-smoothstep(.74,1.04,d));
	track*=1.-rut*(district==1 ? .08+.09*damp : .042);
	float worn=smoothstep(.76,.94,route.g)*(1.-smoothstep(.035,.1,d));
	worn*=mix(.12,.65,smoothstep(.30,.70,patches+.16*grain));
	track=mix(track,vec3(.59,.43,.24),paint*worn);
	vec3 color=mix(soil,track,road);
	// Pilot-only aggregate wear. The same world-space noise breaks the edge
	// so the approaches blend into both the native road and the yard soil.
	float service=smoothstep(.04,.77,route.b+(patches-.5)*.11);
	vec3 aggregate_track=mix(vec3(.39,.335,.245),vec3(.50,.423,.306),patches);
	color=mix(color,aggregate_track,service*.84);
	ALBEDO=color*(.958+.17*aggregate+.093*(patches-.5));
	// Small relief catches light without moving the driving plane or pickups.
	float relief=(.061*patches+.01*grain*detail)*(1.-road*.66);
	vec3 raised=VERTEX+NORMAL*relief;
	vec3 face=cross(dFdx(raised),dFdy(raised));
	if (dot(face,face)>.00000001) {
		NORMAL=normalize(face)*sign(dot(face,NORMAL));
	}
	ROUGHNESS=.96-.29*damp;
	SPECULAR=.21;
}
