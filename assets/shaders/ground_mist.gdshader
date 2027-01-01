// ground_mist.gdshader
// Mist over the grounds, seen from the attic roof. Two copies of the same
// cloudy picture drift over each other in different directions; where both are
// bright there is mist, so its shape keeps changing.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform sampler2D clouds : repeat_enable, filter_linear_mipmap;
uniform vec3 mist_color : source_color = vec3(0.17, 0.19, 0.23);
uniform float thickness : hint_range(0.0, 1.0) = 0.4;
uniform float size = 34.0;      // metres for one copy of the picture
uniform vec2 wind = vec2(0.9, 0.35);   // metres per second
uniform float flash = 0.0;      // set by roof_storm.gd during lightning

varying vec3 place;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 spot = place.xz;
	float a = texture(clouds, (spot + wind * TIME) / size).r;
	float b = texture(clouds, (spot * 1.7 - wind.yx * TIME * 0.7) / size + 0.37).r;
	float cloud = smoothstep(0.34, 0.85, a * 0.6 + b * 0.5);
	// Fade out at the edges of the sheet, so you never see where it ends.
	vec2 from_middle = abs(UV - 0.5) * 2.0;
	float edge = smoothstep(1.0, 0.6, max(from_middle.x, from_middle.y));
	ALBEDO = mist_color * (1.0 + flash * 2.2);
	ALPHA = cloud * thickness * edge;
}
