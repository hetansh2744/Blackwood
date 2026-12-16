// pine_needles.gdshader
// Pine branch cards that sway in the wind. The higher a vertex is on the
// tree, the more it moves, so the trunk base stays put and the tops sway.
// Works in both renderers (desktop and web).
shader_type spatial;
render_mode cull_disabled;

uniform sampler2D branch_texture : source_color, filter_linear_mipmap, repeat_disable;
uniform vec3 tint : source_color = vec3(0.55, 0.62, 0.55);
uniform float wind_strength = 0.035;   // metres of sway per metre of height
uniform float wind_speed = 0.9;
uniform float alpha_cutoff = 0.45;

void vertex() {
	// Each tree gets its own timing from where it stands, so they don't all
	// sway together like a marching band.
	vec3 tree_pos = NODE_POSITION_WORLD;
	float phase = tree_pos.x * 0.37 + tree_pos.z * 0.21;
	float h = max(VERTEX.y, 0.0);
	float sway = sin(TIME * wind_speed + phase) + 0.35 * sin(TIME * wind_speed * 2.7 + phase * 1.7);
	VERTEX.x += sway * wind_strength * h;
	VERTEX.z += cos(TIME * wind_speed * 0.8 + phase) * wind_strength * 0.5 * h;
}

void fragment() {
	vec4 c = texture(branch_texture, UV);
	if (c.a < alpha_cutoff) {
		discard;
	}
	ALBEDO = c.rgb * tint;
	ROUGHNESS = 0.9;
	SPECULAR = 0.2;
}
