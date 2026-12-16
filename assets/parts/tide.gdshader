shader_type spatial;
uniform vec2 wreck_center;
uniform vec2 drowned_center;
uniform float tide = 0.;
uniform sampler2D shore : filter_linear, repeat_disable;
render_mode specular_disabled;
varying vec3 world_p;
void vertex() { world_p=(MODEL_MATRIX*vec4(VERTEX,1)).xyz; }

void fragment() {
	vec2 p = world_p.xz;
	float coast = 4.0*texture(shore,((p+vec2(92.,96.))*4.+.5)/vec2(736.,564.)).r;
	float wave = sin(3.4*p.y+tide*.74+sin(p.x*1.2)+sin(p.y*1.6+p.x*.74)*.9+sin(p.x*.44+p.y*.47)*3.);
	float ripple = sin(9.0*p.y-tide*.89+3.0*wave+p.x*1.6+sin(p.x*.31+p.y*.88)*4.);
	float depth = smoothstep(.1,4.0,coast+.22*wave);
	vec3 water = mix(vec3(.08,.47,.49),vec3(.06,.23,.31),depth);
	float light = ripple+.6*sin(4.0*p.x+p.y)+.35*wave;
	water += .013*floor(light*1.6);
	float wash = coast+.065*wave+.038*ripple;
	water *= mix(.48,1.,smoothstep(.0,.42,wash));
	float foam = 1.-smoothstep(.035,.13,abs(wash-1.42));
	float glints = smoothstep(1.76,1.94,light);
	ALBEDO = mix(water,vec3(.75,.99,.91),max(foam*.8,glints*.31));
	// Trace both halves at sea level, including the transverse break. All foam
	// belongs to this water surface; no transparent plates or depth offsets.
	vec2 hull = p-wreck_center;
	if (abs(hull.x)<8. && abs(hull.y)<4.) {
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
	vec2 shoal = p-drowned_center;
	if (abs(shoal.x)<4.2 && abs(shoal.y)<2.6) {
		float low_hull = length(vec2(shoal.x/3.5,(shoal.y+.19)/1.35));
		float swell = .066*sin(tide*2.35-shoal.x*1.1)+.054*ripple;
		float wake = 1.-smoothstep(.04,.25,abs(low_hull-1.+swell));
		float fade = .13+.24*smoothstep(.02,.84,sin(tide*2.35-shoal.x*.85)+.32*wave);
		ALBEDO = mix(ALBEDO,vec3(.69,.90,.86),wake*fade);
	}
	// Pump discharge fans south from the impact point.
	vec2 delta = p-vec2(-63.,8.18);
	if (dot(delta,delta)<36.) {
		float spread = 1.+.32*max(delta.y,0.);
		float plume = length(vec2((delta.x+.15*wave)/spread,(delta.y-1.25)*.46));
		float sludge = 1.-smoothstep(.42,1.38,plume+.095*ripple);
		ALBEDO = mix(ALBEDO,vec3(.27,.34,.075)+.032*wave,.89*sludge);
		float ring = length(delta)+.045*ripple;
		float bubbles = smoothstep(.67,.96,sin(18.*ring-4.*tide));
		ALBEDO = mix(ALBEDO,vec3(.69,.75,.32),bubbles*(1.-smoothstep(.22,1.26,ring)));
	}
}
