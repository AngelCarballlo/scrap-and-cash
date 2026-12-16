shader_type spatial;
render_mode specular_disabled;
uniform float flow_time;
uniform float clarifier = 0.;
varying vec3 stream_p;

void vertex() {
	stream_p = VERTEX;
	// Each pressure stroke reaches the slick 0.55 s after leaving the lip.
	float flight = UV.y > 0.5 ? 1.0 : UV.x;
	float pulse = 0.5 + 0.5*cos(TAU*(flow_time - 0.55*flight)/1.6);
	float surge = pulse*pulse*pulse*pulse;
	if (UV.y > 0.5) {
		float crest = sin(17.0*VERTEX.x + 12.0*VERTEX.z - 10.0*flow_time);
		float tip = max(0.0,VERTEX.y + 1.49);
		VERTEX.y += (0.085*surge + 0.06*crest)*(1.0 - smoothstep(0.26,0.84,UV.x));
		VERTEX.y += tip*(0.37*surge + 0.33*crest);
		VERTEX.x += tip*0.21*sin(12.0*VERTEX.z - 7.0*flow_time);
	} else {
		float free = smoothstep(-0.02,0.32,flight);
		float eddy = sin(19.0*flight - 24.0*flow_time + 2.0*NORMAL.x);
		VERTEX += NORMAL*(0.047*surge + 0.022*eddy)*free;
		VERTEX.x += 0.036*sin(9.0*flight - 7.0*flow_time)*free;
	}
}

void fragment() {
	vec3 dark = vec3(0.126,0.205,0.036);
	vec3 moss = vec3(0.385,0.49,0.09);
	vec3 foam = vec3(0.71,0.8,0.34);
	dark = mix(dark,vec3(.024,.135,.147),clarifier);
	moss = mix(moss,vec3(.047,.422,.46),clarifier);
	foam = mix(foam,vec3(.51,.86,.75),clarifier);
	if (UV.y > 0.5) {
		float ripple = sin(22.0*UV.x - 10.0*flow_time + 2.0*sin(12.0*stream_p.x));
		float churn = sin(22.0*stream_p.z + 11.0*stream_p.x + 5.0*flow_time);
		float bubble = smoothstep(-0.16,0.9,ripple + 0.81*churn);
		ALBEDO = mix(moss,foam,0.87*bubble);
	} else {
		float phase = 12.0*UV.x - 19.0*flow_time + 1.8*sin(16.0*stream_p.x);
		float lane = sin(24.0*stream_p.x + 0.55*sin(phase));
		float froth = smoothstep(1.05,1.9,lane + sin(phase));
		ALBEDO = mix(dark,moss,0.44 + 0.27*lane + 0.17*sin(phase));
		ALBEDO = mix(ALBEDO,foam,froth*0.49 + 0.42*smoothstep(0.82,1.0,UV.x));
	}
	ROUGHNESS = 0.46;
}
