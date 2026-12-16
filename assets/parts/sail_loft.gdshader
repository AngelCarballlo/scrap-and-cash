shader_type spatial;

uniform vec3 actor;
uniform vec2 radius;

void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.78;
	vec3 at = (VIEW_MATRIX * vec4(actor, 1.0)).xyz;
	if (!IN_SHADOW_PASS && VERTEX.z > at.z) {
		// Open the back edge, not a porthole in the gable. Keep the front
		// half of the roof and keep casting the shadow on the ground.
		vec2 delta = VERTEX.xy * (at.z / VERTEX.z) - at.xy;
		delta.y = min(delta.y - 0.10, 0.0);
		float dist = length(delta / (radius * vec2(1.41, 1.34)));
		float grain = fract(52.982 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711, 0.00584))));
		if (smoothstep(0.83, 1.19, dist) < grain) {
			discard;
		}
	}
}
