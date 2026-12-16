shader_type spatial;
render_mode specular_disabled;
uniform float flow_time;
varying vec3 stream_p;

void vertex() {
	stream_p = VERTEX;
	VERTEX.x += .026*sin(9.*VERTEX.z-7.*flow_time)*VERTEX.z;
}

void fragment() {
	float along = stream_p.z-.48*stream_p.y;
	float current = 13.*along-22.*flow_time+sin(28.*stream_p.x);
	float scum = smoothstep(.45,1.,sin(current)+.3*sin(2.7*current));
	ALBEDO = mix(vec3(.12,.18,.022),vec3(.43,.5,.065),scum);
	ROUGHNESS = .47;
}
