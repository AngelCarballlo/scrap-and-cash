shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

// Each quad is anchored at its landing. After a shower streak hits, the
// same two triangles lie flat and carry its expanding broken ring.
uniform bool snow;
uniform float gust_time;
uniform float intensity;
varying float opacity;
varying float landing;
varying float grain;

void vertex() {
	float age = INSTANCE_CUSTOM.x;
	float size = INSTANCE_CUSTOM.y;
	float phase = INSTANCE_CUSTOM.z * TAU;
	grain = INSTANCE_CUSTOM.z;
	float hit = snow ? .90 : .76;
	float air = max(0., 1. - age / hit);
	landing = max(0., (age - hit) / (1. - hit));
	float gust = sin(gust_time * 1.27 + MODEL_MATRIX[3].z * .23 + phase * .34);
	opacity = intensity * INSTANCE_CUSTOM.w * smoothstep(0., .08, age)
		* (1. - smoothstep(.03, 1., landing));
	vec2 q = VERTEX.xy;
	if (snow) {
		// Rotation, an eddy across the fall, and a short rest on the ground.
		float spin = phase + gust_time * (.68 + size);
		vec2 turn = vec2(cos(spin), sin(spin));
		vec2 tile = vec2(dot(q, turn), dot(q, vec2(-turn.y, turn.x)));
		vec3 face = INV_VIEW_MATRIX[0].xyz * tile.x + INV_VIEW_MATRIX[1].xyz * tile.y;
		float bank = smoothstep(0., .06, air);
		VERTEX = mix(vec3(tile.x, 0., -tile.y), face, bank) * (.086 + .15 * size);
		VERTEX += vec3(-1.32 * air + .56 * gust * bank, 5.5 * air, .41 * turn.y * bank);
		opacity *= .70 + .25 * size;
	} else if (air > 0.) {
		vec3 axis = vec3(-.24 - .15 * size - .13 * gust, 1., -.08 - .04 * gust);
		vec3 width = normalize(cross(axis, INV_VIEW_MATRIX[2].xyz));
		float height = 5.7 * air;
		VERTEX = width * q.x * (.19 + .20 * size)
			+ axis * (height + q.y * min(height * 2., .33 + .42 * size));
		opacity *= .48 + .35 * size;
	} else {
		float radius = (.19 + .15 * size) * (.29 + .71 * landing);
		VERTEX = vec3(q.x, 0., -q.y) * 2. * radius;
		opacity *= .72;
	}
}

void fragment() {
	vec2 p = UV * 2. - 1.;
	float shape;
	if (snow) {
		vec2 a = abs(p);
		float branch = min(a.y, abs(dot(a, vec2(.866, -.5))));
		float core = 1. - smoothstep(.28, .65, length(p));
		shape = max(core, 1. - smoothstep(.07, .27, branch)) * (1. - smoothstep(.7, 1., length(p)));
		ALBEDO = vec3(.93, .98, 1.);
	} else if (landing > 0.) {
		float ring = 1. - smoothstep(.048, .25, abs(length(p) - .76));
		shape = ring * (.3 + .7 * smoothstep(.2, .68, abs(p.y + p.x * .36)));
		ALBEDO = vec3(.78, .93, 1.);
	} else {
		// A few fine, off-centre drops travel in the same gust as the streak.
		shape = (1. - smoothstep(.04, .25, abs(p.x))) * smoothstep(.0, .65, UV.y)
			* (1. - smoothstep(.76, 1., UV.y));
		float tiny = abs(p.x - sign(grain - .5) * (.48 + .37 * grain));
		float dash = 1. - smoothstep(.05, .19, tiny);
		shape += dash * smoothstep(.09,.37,abs(grain-.5)) * .61
			* (1. - smoothstep(.04,.23,abs(UV.y - (.2 + .54 * grain))));
		ALBEDO = vec3(.74, .88, 1.);
	}
	ALPHA = opacity * shape;
}
