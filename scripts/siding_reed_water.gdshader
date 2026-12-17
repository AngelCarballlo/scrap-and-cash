shader_type spatial;
render_mode unshaded, cull_disabled;

uniform bool running = false;
uniform float shift = 0.0;

void fragment() {
	float t = running ? shift * 6.28318 : 0.0;
	float wiggle = sin(UV.y * 19.0 + UV.x * 11.0 + t) * 0.026;
	float current = 0.5 + 0.5 * sin((UV.x + wiggle) * 26.0 + UV.y * 36.0 - t * 3.0);
	float side = 1.0 - abs(UV.x * 2.0 - 1.0);
	float glitter = smoothstep(0.73, 1.0, current) * (0.32 + side * 0.49);
	float fade = running ? 1.0 : 0.33;
	vec3 shoulder = vec3(0.030, 0.085, 0.094);
	vec3 center = vec3(0.068, 0.202, 0.216);
	vec3 reflection = vec3(0.135, 0.394, 0.39);
	ALBEDO = mix(shoulder, center, side);
	ALBEDO = mix(ALBEDO, reflection, glitter * fade);
}
