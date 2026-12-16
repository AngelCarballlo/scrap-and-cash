shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform int district;
uniform float coating = 0.;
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

	vec4 route=texture(roads,(p+vec2(80.,86.)+.0625)/vec2(160.,112.));
	float d=route.r*2.2;
	float shoulder=d+(patches-.5)*.49+(grain-.5)*.15*detail;
	float road=1.-smoothstep(1.05,1.93,shoulder);
	float rut=smoothstep(.31,.60,d)*(1.-smoothstep(.74,1.04,d));
	track*=1.-rut*(district==1 ? .08+.09*damp : .042);
	float worn=smoothstep(.76,.94,route.g)*(1.-smoothstep(.035,.1,d));
	worn*=mix(.12,.65,smoothstep(.30,.70,patches+.16*grain));
	track=mix(track,vec3(.59,.43,.24),paint*worn);
	vec3 color=mix(soil,track,road);
	// The little service tracks are in the same triangles as the surrounding soil.
	// Keep the coarse wear in the road mask and let the existing grain break its edge.
	float wear=(1.-smoothstep(.60,.985,1.-route.b+(patches-.5)*.33))*smoothstep(.0,.075,route.b);
	float standing_water=.0;
	if (wear>.0 && district==1) {
		float tire=1.-smoothstep(.072,.124,abs(route.a-.40+(grain-.5)*.068*detail));
		float silt=smoothstep(.33,.64,patches);
		vec3 packed=mix(vec3(.276,.241,.178),vec3(.408,.340,.241),silt);
		damp=max(damp,.38+wear*.28*tire);
		packed=mix(packed,vec3(.214,.216,.171),tire*(.23+.40*silt));
		// The loading ruts taper into the through road, not across it.
		float merge=smoothstep(.70,1.80,d);
		color=mix(color,packed,wear*.87*merge);
	}
	if (district==1) {
		// The traversable mud bank holds irregular pools where the yard
		// meets the dyke; stay on the same height as the full field.
		vec2 bank=abs(p-vec2(-42.5,-6.));
		float silt_margin=max(bank.x/5.5,bank.y/3.);
		float flood=1.-smoothstep(.77,1.19,silt_margin+(patches-.53)*.39);
		vec2 verge=vec2(abs(p.x+35.57),p.y+8.);
		float berm=1.-smoothstep(.73,1.24,length(verge*vec2(.65,.24))+(patches-.5)*.51);
		flood=max(flood,berm*.65);
		float seep=noise(q*vec2(1.34,.88)+vec2(7.5,1.4));
		float pools=smoothstep(.65,.80,seep+.25*mottled);
		standing_water=pools*flood*(1.-wear*.87);
		color=mix(color,vec3(.219,.203,.158)*(.87+patches*.23),flood*(.25+.27*damp)*(1.-wear));
		color=mix(color,vec3(.269,.305,.237)*(.64+.36*patches),standing_water*.76);
	}
	// Same shoreline as the water, feathered into the walking plane.
	float coast=texture(shore_rock,(p+vec2(92.125,96.125))/vec2(184.,141.)).r*16.;
	if (district==4) {
		// Unchanged iron ridge from the first pass.
		float scarp=(1.-smoothstep(.06,.91+patches*.52,coast+(patches-.5)*.86))*(1.-road*.88);
		color=mix(color,vec3(.38,.275,.195)*(.69+.38*patches),scarp*.73);
		float damp_turf=smoothstep(.45,1.10,coast)*(1.-smoothstep(1.12,3.08,coast))*smoothstep(.43,.71,patches);
		color=mix(color,vec3(.236,.259,.139)*(.82+.21*broad),damp_turf*.54*(1.-road));
	} else if (district>=1 && district<=3) {
		float apron=max(road,wear);
		vec2 landing=vec2(-55.,12.5);
		vec3 rim=vec3(.295,.281,.190);
		if (district==2) {
			landing=vec2(66.,4.8);
			rim=vec3(.238,.278,.297);
			apron=max(apron,1.-smoothstep(2.89,4.23,distance(p,vec2(41.3,-7.2))));
		} else if (district==3) {
			landing=vec2(-9.,-41.);
			rim=vec3(.309,.278,.226);
		} else {
			// No stain under the pump buildings, discharge, charging bay
			// or the silt gate's cast running surface.
			float pump=(1.-smoothstep(-57.9,-56.2,p.x))*smoothstep(-1.3,.1,p.y);
			vec2 casting=abs(p-vec2(-35.6,-8.));
			float sill=1.-smoothstep(.99,1.28,max(casting.x/1.24,casting.y/3.31));
			float charger=1.-smoothstep(3.1,4.7,distance(p,vec2(-43.,-5.)));
			apron=max(apron,max(pump,max(sill,charger)));
		}
		apron=max(apron,1.-smoothstep(1.22,2.42,distance(p,landing)));
		float shingle=(1.-smoothstep(.065,.88+patches*.36,coast+(patches-.56)*.75))*(1.-apron);
		float ragged=smoothstep(.19,.68,.63*patches+.31*broad+.06*grain);
		color=mix(color,rim*(.74+.43*patches+.07*detail*grain),shingle*(.35+.37*ragged));
	}
	// Work with the existing banks, worn service spurs and tyre masks. No
	// extra layer over the paths, paving or water; no new texture fetches.
	float wet = 0.;
	float frost = 0.;
	if (coating > 0.) {
		float margin = coating * (1. - max(road, wear));
		if (district == 4) {
			float lee = step(.9999, route.r) * route.a;
			float drift = .42 * broad + .58 * patches + .34 * lee;
			// Crumble only the rim. The wind-packed core muffles the
			// pebbles beneath it, leaving the broad blue undulations.
			float rim = drift + .13 * aggregate * (1. - smoothstep(.35,.53,drift));
			frost = margin * smoothstep(.34, .52, rim);
			vec3 powder = vec3(.538,.596,.657) + .09 * broad;
			vec3 crust = mix(vec3(.276,.248,.229), powder, smoothstep(.43,.57,drift));
			color = mix(color, crust, .85 * frost);
		} else if (district == 1) {
			// The hollows that darken first hold a sliver of the storm sky.
			wet = margin * smoothstep(.26,.72,.62*damp + .38*patches + .11*aggregate);
			color *= 1. - .1 * margin;
			color = mix(color,vec3(.12,.205,.23),.51 * wet);
		}
	}
	ALBEDO=color*(.958+(.17*aggregate+.093*(patches-.5))*(1.-frost));
	// Small relief catches light without moving the driving plane or pickups.
	float relief=(.061*patches+.01*grain*detail*(1.-frost))*(1.-road*.66);
	vec3 raised=VERTEX+NORMAL*relief;
	vec3 face=cross(dFdx(raised),dFdy(raised));
	if (dot(face,face)>.00000001) {
		NORMAL=normalize(face)*sign(dot(face,NORMAL));
	}
	ROUGHNESS=max(.26,.96-.29*damp-.41*standing_water-.19*wet);
	SPECULAR=.21+.23*standing_water+.08*wet;
}
