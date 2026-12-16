shader_type spatial;

uniform vec3 actor;
uniform vec2 radius;

void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.78;
	vec3 at = (VIEW_MATRIX * vec4(actor, 1.0)).xyz;
	if (!IN_SHADOW_PASS && VERTEX.z > at.z) {
		// Project each pixel onto the actor's plane so the opening follows the
		// walking camera and stays the same size in both rendering modes.
		vec2 delta = VERTEX.xy * (at.z / VERTEX.z) - at.xy;
		float dist = length(delta / radius);
		float grain = fract(dot(floor(FRAGCOORD.xy), vec2(0.5, 0.375)) + 0.0625);
		if (smoothstep(0.80, 1.23, dist) < grain) {
			discard;
		}
	}
}
