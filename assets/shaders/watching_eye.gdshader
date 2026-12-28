// watching_eye.gdshader
// Paints an eye on a ball: pupil, pale iris, and a white with red veins.
// The eye looks along the ball's own +Z.
shader_type spatial;
render_mode shadows_disabled;

varying vec3 spot;      // where on the ball are we (length 1)

float wave(float a, float b) {
	return 0.5 + 0.5 * sin(a) * sin(b);
}

void vertex() {
	spot = normalize(VERTEX);
}

void fragment() {
	vec3 p = normalize(spot);
	float away = acos(clamp(p.z, -1.0, 1.0));      // 0 = the middle of the pupil
	float around = atan(p.y, p.x);
	vec3 white = vec3(0.42, 0.36, 0.28);
	// Veins: thin wavy lines that get stronger towards the edge.
	float wiggle = around * 9.0 + sin(away * 16.0 + around * 3.0) * 0.9;
	float vein = smoothstep(0.93, 1.0, abs(sin(wiggle))) * smoothstep(0.55, 1.1, away);
	white = mix(white, vec3(0.4, 0.02, 0.015), vein * 0.85);
	white = mix(white, vec3(0.34, 0.09, 0.07), smoothstep(0.8, 1.3, away) * 0.7);
	// The iris: pale grey-blue, with streaks and a dark ring.
	float streaks = wave(around * 23.0, around * 7.0 + 1.0);
	vec3 iris = mix(vec3(0.3, 0.37, 0.38), vec3(0.6, 0.66, 0.62), streaks);
	iris *= 1.0 - 0.8 * smoothstep(0.4, 0.5, away);
	vec3 colour = mix(iris, white, smoothstep(0.47, 0.52, away));
	colour = mix(vec3(0.0), colour, smoothstep(0.12, 0.15, away));    // a tiny pupil
	// The upper lid throws a shadow on the ball.
	colour *= mix(1.0, 0.45, smoothstep(0.0, 0.6, p.y));
	ALBEDO = colour;
	ROUGHNESS = 0.08;                // wet
	EMISSION = colour * 0.2;         // just visible without a flashlight
}
