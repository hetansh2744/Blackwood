// eye_skin.gdshader
// Grey, wrinkled, dead skin around the watching eye. It is dark in the eye
// socket and fades to black further out, so you never see a whole face.
// "spot" = how far this piece is from the middle of the eye, in metres.
shader_type spatial;
render_mode cull_disabled, shadows_disabled;

uniform vec3 offset;            // where this mesh sits, seen from the eye
uniform float lid = 0.0;        // 1 = this is an eyelid

varying vec3 spot;

void vertex() {
	spot = VERTEX + offset;
}

void fragment() {
	float far = length(spot.xy);
	// Wrinkles: rings around the eye, bent a little so they don't look drawn.
	float bend = sin(spot.x * 95.0) * 0.004 + sin(spot.y * 140.0 + 2.0) * 0.003;
	float ring = 0.5 + 0.5 * sin((far + bend) * 720.0);
	vec3 skin = mix(vec3(0.20, 0.17, 0.155), vec3(0.09, 0.065, 0.06), ring * 0.6);
	float socket = smoothstep(0.035, 0.075, far);              // dark close to the eye
	float fade = 1.0 - smoothstep(0.07, 0.115, far);           // black further out
	vec3 face = skin * mix(0.3, 1.0, socket) * fade;
	ALBEDO = mix(face, vec3(0.12, 0.075, 0.07) * (0.7 + 0.3 * ring), lid);
	ROUGHNESS = 0.6;
	SPECULAR = 0.25 * mix(fade, 1.0, lid);
}
