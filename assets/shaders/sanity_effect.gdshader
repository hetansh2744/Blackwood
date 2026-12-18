// sanity_effect.gdshader
// Full-screen effect for low sanity (Milestone 4, step 5).
// "intensity" goes from 0 (calm: no effect) to 1 (losing your mind):
//  - the picture wobbles slowly, like a heat haze,
//  - red/blue colour edges split apart (chromatic aberration),
//  - the edges of the screen close in with darkness (vignette),
//  - and it pulses with the heartbeat.
// It reads what's already on screen (screen_texture) and redraws it bent.
// Works in both renderers (Forward+ and the web's Compatibility).
shader_type canvas_item;

uniform sampler2D screen_texture : hint_screen_texture, filter_linear_mipmap;
uniform float intensity : hint_range(0.0, 1.0) = 0.0;
uniform float pulse : hint_range(0.0, 1.0) = 0.0;   // set by the heartbeat

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 from_center = uv - vec2(0.5);

	// Slow wobble: shift each spot a little, by a wave that moves over time.
	float wobble = intensity * intensity * 0.006;
	uv.x += sin(uv.y * 14.0 + TIME * 1.7) * wobble;
	uv.y += cos(uv.x * 11.0 + TIME * 1.3) * wobble;

	// The heartbeat "thump" squeezes the picture slightly towards the middle.
	uv -= from_center * pulse * intensity * 0.012;

	// Chromatic aberration: read red and blue from slightly different spots.
	vec2 split = from_center * intensity * 0.012;
	float r = texture(screen_texture, uv + split).r;
	float g = texture(screen_texture, uv).g;
	float b = texture(screen_texture, uv - split).b;
	vec3 colour = vec3(r, g, b);

	// Vignette: darker towards the edges, more as sanity drops.
	float edge = smoothstep(0.25, 0.75, length(from_center) * (1.0 + intensity * 0.6));
	colour *= 1.0 - edge * intensity * (0.75 + pulse * 0.2);
	// Drain the colour a little.
	float grey = dot(colour, vec3(0.299, 0.587, 0.114));
	colour = mix(colour, vec3(grey), intensity * 0.5);

	COLOR = vec4(colour, 1.0);
}
