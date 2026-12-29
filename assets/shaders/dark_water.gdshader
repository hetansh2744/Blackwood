// dark_water.gdshader
// Still, black cellar water that mirrors the room (see water_mirror.gd).
// Two slow patterns of tiny ripples slide over each other, so the mirror
// image and the lamps shimmer.
shader_type spatial;
render_mode blend_mix, depth_draw_opaque;

uniform sampler2D ripples : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D picture : source_color, repeat_disable, filter_linear;
uniform bool has_picture = false;
uniform vec3 colour : source_color = vec3(0.012, 0.016, 0.013);
uniform float size = 0.35;            // ripple patterns per metre
uniform float strength = 0.07;        // 0 = glass
uniform float speed = 0.012;
uniform float mirror : hint_range(0.0, 2.0) = 0.7;

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 at = world.xz * size;
	vec2 a = texture(ripples, at + TIME * vec2(speed, speed * 0.6)).xy - 0.5;
	vec2 b = texture(ripples, at * 1.7 - TIME * vec2(speed * 0.7, speed)).xy - 0.5;
	vec2 tilt = (a + b) * strength;
	NORMAL = normalize((VIEW_MATRIX * vec4(tilt.x, 1.0, tilt.y, 0.0)).xyz);
	// Looking straight down you see a little of the bottom and hardly any
	// mirror image; looking far across the water it's the other way round.
	float across = smoothstep(0.0, 0.75, 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0));
	ALBEDO = colour;
	ROUGHNESS = 0.05;
	SPECULAR = 0.6;
	if (has_picture) {
		vec2 where = vec2(SCREEN_UV.x, 1.0 - SCREEN_UV.y) + tilt * 0.35;
		EMISSION = texture(picture, where).rgb * mirror * mix(0.3, 1.0, across);
	}
	ALPHA = mix(0.75, 0.98, across);
}
