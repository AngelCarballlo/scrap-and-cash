shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled;

uniform float wind_clock = 0.0;

void vertex() {
	// Bend weights are painted into the mesh. The dark root tips never move.
	if (wind_clock > 0.0 && UV.x > 0.0) {
		float shore = dot(VERTEX.xz, vec2(0.64, 0.39));
		float drift = sin(wind_clock * 1.39 - shore);
		float flutter = sin(wind_clock * 2.80 - shore * 1.63 + VERTEX.y * 2.0);
		VERTEX.xz += vec2(0.89, 0.46) * (drift * 0.077 + flutter * 0.029) * UV.x * UV.y;
	}
}

void fragment() {
	ALBEDO = OUTPUT_IS_SRGB ? COLOR.rgb : pow(COLOR.rgb, vec3(2.2));
	ROUGHNESS = 1.0;
}
