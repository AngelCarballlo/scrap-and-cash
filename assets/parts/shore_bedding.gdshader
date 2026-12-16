shader_type spatial;
render_mode cull_disabled, diffuse_burley;

uniform bool tide_face = false;
uniform int shore_profile = 0;
varying vec3 stone_at;

float grain_at(vec2 p) {
	vec2 i=floor(p), f=fract(p);
	f=f*f*(3.-2.*f);
	vec4 v=vec4(dot(i,vec2(127.1,311.7)));
	v+=vec4(0.,127.1,311.7,438.8);
	vec4 taps=fract(sin(v)*43758.5453);
	return mix(mix(taps.x,taps.y,f.x),mix(taps.z,taps.w,f.x),f.y);
}

void vertex() {
	stone_at=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}

void fragment() {
	vec3 color=COLOR.rgb;
	ROUGHNESS=.95;
	if (tide_face || UV.x>.5) {
		vec3 p=stone_at;
		vec2 q=vec2(p.x*.83+p.z*.52,p.x*.51-p.z*.86);
		float angle=abs(dot(normalize(NORMAL),normalize(mat3(VIEW_MATRIX)*vec3(0.,1.,0.))));
		float cliff=tide_face ? 0. : (1.-smoothstep(.24,.88,angle));
		// Give the colour grain a vertical axis on exposed walls while sod
		// and the tidal shelves keep their existing planar projection.
		vec2 bed_uv=q+vec2(1.16,-.89)*p.y*cliff;
		float bank=tide_face ? 0. : UV.y;
		bed_uv+=vec2(.74,.91)*p.y*cliff*bank;
		float body=grain_at(bed_uv*.52);
		float pebbles=grain_at(bed_uv*2.55+vec2(p.y*(1.-.34*cliff),0.));
		float face=tide_face ? 1. : (1.-smoothstep(.57,.92,angle))*.92;
		// Bedding runs across faces but breaks up at the wet foot and in the sod.
		float seam=p.y*(tide_face ? 6.4 : .81)+q.x*(tide_face ? .27 : .11)+body*.71+pebbles*.22;
		// Silt carries a soft high-water line, basalt splits downwards,
		// iron-rich stone exposes oblique planes on the hard headland.
		if (shore_profile==1) {
			seam=p.y*2.41+body*.42+q.x*.069;
			float slump=smoothstep(.31,.68,body+.14*pebbles)*(1.-smoothstep(-.19,-.045,p.y));
			color=mix(color,color*vec3(.86,.79,.63),slump*.78);
			SPECULAR=.19;
		} else if (shore_profile==2) {
			seam=q.x*.72+p.y*.42+pebbles*.25+body*.27;
			float mineral=smoothstep(.22,.68,body+.12*sin(q.x*2.73+p.y*6.95));
			float quiet=smoothstep(60.5,61.8,p.x)*(1.-smoothstep(64.,65.6,p.x))*smoothstep(4.9,6.2,p.z);
			color*=mix(.77+.36*mineral,.91+.10*body,quiet);
			SPECULAR=.27;
		} else if (shore_profile==3) {
			seam=p.y*2.97+q.x*.91+body*.67;
			float iron=smoothstep(.53,.74,body+.17*pebbles);
			float wet_vein=(1.-smoothstep(-.29,-.135,p.y))*smoothstep(-.61,-.34,p.y);
			color=mix(color,color*vec3(1.47,.82,.67),iron*wet_vein*.73);
			SPECULAR=.19;
		}
		float seam_width=max(.025,min(fwidth(seam),.19));
		float bed=1.-smoothstep(.046,.089+seam_width,abs(fract(seam)-.53));
		float outcrop=smoothstep(.44,.72,body*.63+pebbles*.37)*face;
		color*=.83+.28*body+.13*pebbles;
		float fault=tide_face ? smoothstep(.17,.56,body) : smoothstep(.36,.74,.73*body+.27*pebbles)*.53;
		color*=1.-bed*face*(.13+.20*pebbles+.22*float(shore_profile==2))*fault;
		color=mix(color,color*vec3(1.23,1.12,.97),outcrop*.76);
		if (tide_face) {
			float wet=1.-smoothstep(-.53,-.25,p.y+(body-.5)*.2);
			color*=1.-wet*(shore_profile==1 ? .41 : .31);
			ROUGHNESS-=wet*(shore_profile==1 ? .16 : .29);
		} else {
			// Exposed gravel and patches of sod break the broad strata.
			float bare=smoothstep(.31,.69,body*.57+pebbles*.43)*face;
			color*=.9+.13*smoothstep(-.1,.8,p.y);
			color=mix(color,color*vec3(1.19,1.10,.96),bare*.43);
		}
	}
	ALBEDO=color;
}
