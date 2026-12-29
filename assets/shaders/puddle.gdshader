// puddle.gdshader
// A shallow puddle: the stone under it is darker and wet, and it glints when
// your flashlight hits it. The edge is uneven, made with noise.
shader_type spatial;
render_mode blend_mix, depth_draw_never;

uniform sampler2D noise : repeat_enable, filter_linear_mipmap;

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float edge = 1.0 - length(UV - 0.5) * 2.0;              // 1 in the middle, 0 at the rim
	float uneven = texture(noise, world.xz * 0.45).r - 0.5;
	float wet = smoothstep(0.02, 0.2, edge + uneven * 0.75);
	ALBEDO = vec3(0.012, 0.013, 0.012);
	ROUGHNESS = mix(0.4, 0.06, wet);
	SPECULAR = 0.7;
	ALPHA = wet * 0.72;
}
