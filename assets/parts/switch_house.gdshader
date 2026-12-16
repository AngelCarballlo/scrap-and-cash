shader_type spatial;

uniform vec3 actor;
uniform vec2 radius;
// The mountain shares the workshop's actor reveal. UV.x marks just its
// occluding crest so the rest of the batched rock stays fully opaque.
uniform bool shale_only = false;

void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = shale_only ? 0.92 : 0.78;
	if (shale_only && !OUTPUT_IS_SRGB) {
		// Match the original shale's sRGB vertex colors on linear renderers.
		vec3 srgb = COLOR.rgb;
		ALBEDO = mix(srgb / 12.92,pow((srgb + 0.055) / 1.055,vec3(2.4)),step(vec3(0.04045),srgb));
	}
	vec3 at = (VIEW_MATRIX * vec4(actor, 1.0)).xyz;
	// A vehicle extends back across its centre plane. Clear just that
	// thickness of shale, otherwise a triangle can cut across its body.
	float body_depth = shale_only ? radius.x * 0.63 : 0.0;
	if (!IN_SHADOW_PASS && (!shale_only || UV.x > 0.5) && VERTEX.z > at.z - body_depth) {
		// Project each pixel onto the actor's plane so the opening follows the
		// walking camera and stays the same size in both rendering modes.
		vec2 delta = VERTEX.xy * (at.z / VERTEX.z) - at.xy;
		vec2 aperture = delta / radius;
		float near_edge = 0.80;
		float far_edge = 1.23;
		vec2 pixel = floor(FRAGCOORD.xy);
		float grain = fract(dot(pixel, vec2(0.5, 0.375)) + 0.0625);
		if (shale_only) {
			// Fine non-directional grain avoids striped halos on broad
			// rock, and a little extra room below reveals nearby footing.
			aperture.x *= 1.0 - 0.09 * smoothstep(0.12, 0.69, -aperture.y);
			near_edge = 0.86;
			far_edge = 1.11;
			grain = fract(52.9829189 * fract(dot(pixel, vec2(0.06711056, 0.00583715))));
		}
		if (smoothstep(near_edge, far_edge, length(aperture)) < grain) {
			discard;
		}
	}
}
