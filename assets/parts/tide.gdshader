shader_type spatial;
render_mode specular_disabled;
uniform vec2 wreck_center;
uniform vec2 drowned_center;
uniform float tide = 0.;
uniform float clarifier = 0.;
uniform sampler2D shore : filter_linear, repeat_disable;
uniform sampler2D surf_field : filter_linear_mipmap, repeat_enable;
uniform vec4 sea_state; // sunset, cloud cover, breaker phase, speed
uniform vec4 boat_wake; // position XZ, forward XZ
varying vec3 world_p;
void vertex() { world_p=(MODEL_MATRIX*vec4(VERTEX,1)).xyz; }

// Bow wave, two breaking shoulders and turbulent water between them.
// Drawn into the sea itself; no transparent trails or floating geometry.
vec3 slipstream(vec3 sea, vec2 offset, vec4 chop) {
	float power = sea_state.w;
	vec2 forward = boat_wake.zw;
	float aft = .95-dot(offset,forward);
	float beam = abs(dot(offset,vec2(forward.y,-forward.x)));
	// A dim collar anchors even a moored boat. Only speed makes a V.
	float flutter = (chop.g-.5)*.30+(chop.b-.5)*.19;
	float hull = max(beam-.65,abs(.95-aft)-1.)+.38*flutter;
	float contact = 1.-smoothstep(.0,.27,abs(hull));
	sea = mix(sea,vec3(.39,.75,.73),contact*(.38+.35*chop.a));
	float trail = 1.-smoothstep(1.7,2.1+3.8*power,aft);
	float wedge = max(-aft-.16,beam-.68-.31*aft)+flutter;
	float bow = 1.-smoothstep(.024,.225,abs(wedge));
	float wavelet = (1.-smoothstep(.016,.16,abs(wedge+.34)))*smoothstep(.12,.52,aft);
	float inner = max(beam-.48-.12*aft,1.82-aft);
	float bubbles = smoothstep(.44,.8,.42*chop.a+.58*chop.b);
	float churn = (1.-smoothstep(-.1,.19,inner+flutter))*(.28+.65*bubbles);
	float edge = max(max(bow*(.48+.55*chop.a),wavelet*bubbles),churn);
	sea = mix(sea,vec3(.11,.64,.65),power*trail*.46*(1.-smoothstep(.0,.48,wedge)));
	return mix(sea,vec3(.72,.91,.85),power*trail*min(1.,edge));
}

void fragment() {
	vec2 p = world_p.xz;
	float coast = 4.0*texture(shore,((p+vec2(92.,96.))*4.+.5)/vec2(736.,564.)).r;
	// Two crossed, wind-driven scales. Packed height, windward slope,
	// capillary ripples and foam; mip filtering keeps distant details quiet.
	vec4 sea = texture(surf_field,p*vec2(.043,.061)+fract(vec2(-.017,.055)*tide));
	vec2 crosswind = vec2(p.x-.33*p.y,p.y+.33*p.x);
	vec4 chop = texture(surf_field,crosswind*vec2(.093,.145)+fract(vec2(.016,.052)*tide)+.036*sea.rg);
	float face = dot(vec3(sea.g,chop.r,chop.b),vec3(.53,.32,.15));
	float lift = .74*sea.r+.26*chop.g;
	float lip = smoothstep(.57,.615,face);
	float trench = smoothstep(.17,.78,lift);
	vec3 water = mix(vec3(.059,.19,.30),vec3(.079,.302,.395),trench);
	water += vec3(.005,.044,.051)*(lip+.56*(chop.b-.5));
	float cloud = sea_state.y;
	float sunset = sea_state.x*(1.-cloud*.73);
	float sheen = smoothstep(.38,.83,face)*(1.-dot(NORMAL,VIEW));
	vec3 sky = mix(vec3(.44,.75,.86),vec3(.99,.52,.33),sunset);
	water = mix(water,sky,sheen*(.37+.37*sunset));
	water = mix(water,vec3(.19,.34,.40),cloud*.32);

	if (coast<4.) {
		// Broken sheets follow the actual islands, not the camera. Let
		// the wash catch on the shelves and fall apart on the ebb.
		float wash = coast+.84*(lift-.5)+.39*(chop.g-.5)+.15*(chop.b-.5);
		float shelf = 1.-smoothstep(.94,3.98,wash);
		float reach = 1.-smoothstep(3.35,4.,coast);
		float pools = smoothstep(.66,.95,chop.a+.25*(sea.r-.5));
		vec3 shoal = mix(vec3(.082,.415,.46),vec3(.16,.63,.57),.42*lip+.42*lift+.16*pools);
		water=mix(water,shoal,shelf*reach);
		float arc = abs(fract(.31*wash+sea_state.z+.117)-.5);
		float foam = 1.-smoothstep(.017,.107,arc);
		float froth = .32*chop.a+.30*chop.r+.15*sea.g+.14*chop.b;
		float fringe = 1.-smoothstep(.28,1.64,wash);
		float foam_light = smoothstep(.54,.83,froth+.31*foam+.21*fringe);
		water = mix(water,vec3(.65,.84,.775),foam_light*reach*(.31+.63*shelf));
		water *= .63+.37*smoothstep(-.10,.48,wash);
	}
	float fleck = smoothstep(.765,.915,.52*chop.b+.28*chop.r+.20*sea.g);
	float glint = fleck*(1.-cloud*.78)*(.52+.38*lip);
	water = mix(water,mix(vec3(.71,.95,1.),vec3(1.,.88,.59),sunset),glint);
	vec2 boat = p-boat_wake.xy;
	if (dot(boat_wake.zw,boat_wake.zw)>.5 && dot(boat,boat)<36.) {
		water = slipstream(water,boat,chop);
	}
	ALBEDO = water;
	// Keep the original districts' local disturbances and their exact
	// phase relative to the sound beds, spray and the breaking crests.
	vec2 hull = p-wreck_center;
	vec2 shoal = p-drowned_center;
	vec2 delta = p-vec2(-63.,8.18);
	bool freighter = abs(hull.x)<8. && abs(hull.y)<4.;
	bool sloop = abs(shoal.x)<4.2 && abs(shoal.y)<2.6;
	bool outlet = dot(delta,delta)<36.;
	float wave = 0.;
	float ripple = 0.;
	if (freighter || sloop || outlet) {
		wave = sin(3.4*p.y+tide*.74+sin(p.x*1.2)+sin(p.y*1.6+p.x*.74)*.9+sin(p.x*.44+p.y*.47)*3.);
		ripple = sin(9.0*p.y-tide*.89+3.0*wave+p.x*1.6+sin(p.x*.31+p.y*.88)*4.);
	}
	// Trace both halves at sea level, including the transverse break. All foam
	// belongs to this water surface; no transparent plates or depth offsets.
	if (freighter) {
		float after_beam = abs(hull.y-.11)-1.51+.58*max(-4.90-hull.x,0.);
		float transom = max(-5.96-hull.x,hull.x+.42);
		float corner = max(.64-abs(transom-after_beam),0.);
		float aft = max(transom,after_beam)+.40*corner*corner;
		float taper = .14*max(hull.x-2.25,0.)+.34*max(hull.x-3.58,0.)+.28*max(hull.x-4.25,0.);
		float fore_beam = abs(hull.y-.29)-1.51+taper;
		corner = max(.50-abs(1.44-hull.x-fore_beam),0.);
		float fore = max(1.44-hull.x,fore_beam)+.50*corner*corner;
		float edge = min(aft,fore)+.105*wave+.066*ripple;
		float hit = smoothstep(.40,.98,sin(tide*2.35-hull.x*.83));
		float width = .20+.48*hit;
		float fringe = 1.-smoothstep(.055,width,abs(edge-.08));
		float cells = smoothstep(-.85,.32,ripple+.34*wave);
		float arc = sin(edge*12.-tide*3.4+wave);
		float backwash = smoothstep(.53,.96,arc);
		float shoal_light = 1.-smoothstep(.15,1.52,abs(edge));
		float froth = max(fringe*(.52+.45*hit),backwash*shoal_light*cells*.86);
		ALBEDO = mix(ALBEDO,vec3(.11,.56,.58),shoal_light*(.38+.25*hit));
		ALBEDO = mix(ALBEDO,vec3(.80,.99,.94),smoothstep(.13,.75,froth));
	}
	// A smaller wash traces only the exposed edge of the lower wreck.
	if (sloop) {
		float low_hull = length(vec2(shoal.x/3.5,(shoal.y+.19)/1.35));
		float swell = .066*sin(tide*2.35-shoal.x*1.1)+.054*ripple;
		float wake = 1.-smoothstep(.04,.25,abs(low_hull-1.+swell));
		float fade = .13+.24*smoothstep(.02,.84,sin(tide*2.35-shoal.x*.85)+.32*wave);
		ALBEDO = mix(ALBEDO,vec3(.69,.90,.86),wake*fade);
	}
	// Pump discharge fans south from the impact point.
	if (outlet) {
		float spread = 1.+.32*max(delta.y,0.);
		float plume = length(vec2((delta.x+.15*wave)/spread,(delta.y-1.25)*.46));
		float sludge = 1.-smoothstep(.42,1.38,plume*(1.+.82*clarifier)+.095*ripple);
		ALBEDO = mix(ALBEDO,vec3(.27,.34,.075)+.032*wave,.89*sludge*(1.-.78*clarifier));
		float ring = length(delta)+.045*ripple;
		float bubbles = smoothstep(.67,.96,sin(18.*ring-4.*tide));
		ALBEDO = mix(ALBEDO,mix(vec3(.69,.75,.32),vec3(.43,.88,.84),clarifier),bubbles*(1.-smoothstep(.22,1.26,ring)));
	}
}
