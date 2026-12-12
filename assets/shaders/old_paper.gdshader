// old_paper.gdshader
// Draws an aged, crinkled sheet of paper entirely with maths (no image
// file needed): yellowed colour, brown water stains, two fold creases,
// fine crinkles, and dark ragged edges.
//
// New concept: a SHADER is a tiny program that runs on the graphics card
// for every pixel and decides its colour. "canvas_item" shaders are for 2D/UI.
shader_type canvas_item;

uniform vec4 paper_color : source_color = vec4(0.82, 0.73, 0.54, 1.0);
uniform vec4 stain_color : source_color = vec4(0.45, 0.30, 0.12, 1.0);
uniform vec4 edge_color : source_color = vec4(0.16, 0.09, 0.04, 1.0);
uniform float age : hint_range(0.0, 1.0) = 0.7;   // 0 = fairly clean, 1 = very old
uniform float seed = 1.0;                          // change per note for different stains

// Pseudo-random number from a position.
float hash(vec2 p) {
	return fract(sin(dot(p + seed, vec2(127.1, 311.7))) * 43758.5453);
}

// Smooth random "value noise".
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x),
	           mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

// Several layers of noise added together = natural-looking blotches.
float fbm(vec2 p) {
	float value = 0.0;
	float amplitude = 0.5;
	for (int i = 0; i < 5; i++) {
		value += amplitude * noise(p);
		p *= 2.0;
		amplitude *= 0.5;
	}
	return value;
}

void fragment() {
	vec2 uv = UV;

	// Base paper with uneven yellowing.
	float blotch = fbm(uv * 5.0);
	vec3 col = paper_color.rgb * (0.82 + 0.28 * blotch);

	// Brown stains (like old water or tea marks).
	float stains = smoothstep(0.52, 0.78, fbm(uv * 2.5 + vec2(4.2, 1.3)));
	col = mix(col, stain_color.rgb, stains * 0.45 * age);

	// Two fold creases (the page was folded in four).
	float wobble = (noise(uv * 18.0) - 0.5) * 0.012;
	float fold_h = 1.0 - smoothstep(0.0, 0.005, abs(uv.y - 0.5 + wobble));
	float fold_v = 1.0 - smoothstep(0.0, 0.005, abs(uv.x - 0.5 - wobble));
	col *= 1.0 - 0.22 * (fold_h + fold_v);

	// Fine crinkles across the whole sheet.
	float crinkle = fbm(uv * vec2(22.0, 28.0));
	col *= 0.9 + 0.15 * crinkle;

	// Dark, burnt-looking ragged edges.
	vec2 d = min(uv, 1.0 - uv);
	float edge = min(d.x, d.y) + (fbm(uv * 10.0) - 0.5) * 0.035;
	float dark = 1.0 - smoothstep(0.0, 0.1, edge);
	col = mix(col, edge_color.rgb, dark * 0.85 * age);

	// Torn edge: pixels right at the border become see-through.
	float alpha = smoothstep(0.0, 0.006, edge);

	COLOR = vec4(col, alpha);
}
