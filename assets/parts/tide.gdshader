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
	// The swell moves down the hull, breaks into foam, then retreats.
	vec2 hull = p-wreck_center;
	if (abs(hull.x)<7. && abs(hull.y)<4.) {
		float crest = sin(tide*2.35-hull.x*.83);
		float beam = 1.63-.23*max(hull.x-2.,0.)-.14*max(-hull.x-3.,0.);
		float edge = abs(hull.y)-beam+.065*ripple;
		float hit = smoothstep(.5,.99,crest);
		float width = .24+.54*hit;
		float band = 1.-smoothstep(.04,width,abs(edge-.1));
		float retreat = smoothstep(.75,1.,sin(edge*14.-tide*3.4+wave))*(1.-smoothstep(.1,1.45,abs(edge)));
		float ends = smoothstep(-5.3,-2.8,hull.x)*(1.-smoothstep(5.3,6.45,hull.x));
		ALBEDO = mix(ALBEDO,vec3(.76,.98,.90),ends*max(retreat*.46,band*(.43+.5*hit)));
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
