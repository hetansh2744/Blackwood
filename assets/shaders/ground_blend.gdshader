// ground_blend.gdshader
// The ground of an outdoor level. It mixes three real textures so the
// ground never looks like the same tile repeated:
//   - forest floor with dry grass and twigs (most of the ground)
//   - decaying leaves (blotchy patches, chosen by a noise picture)
//   - gravel (only where the path mask picture is white: the driveway)
// Everything is placed by world position, so it works on any ground shape.
shader_type spatial;

uniform sampler2D floor_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D floor_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D floor_orm : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D leaves_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D leaves_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D leaves_orm : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D gravel_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D gravel_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D gravel_orm : filter_linear_mipmap_anisotropic, repeat_enable;

// Black-and-white top-down picture of the level: white = gravel path.
uniform sampler2D path_mask : filter_linear;
uniform vec2 mask_origin = vec2(-80.0, -95.0);   // world X/Z of the picture's top-left
uniform vec2 mask_size = vec2(160.0, 190.0);     // metres covered by the picture
// Soft cloudy noise used to place leaf patches and light/dark variation.
uniform sampler2D patch_noise : filter_linear_mipmap, repeat_enable;

uniform float floor_tile = 3.0;    // metres per texture repeat
uniform float leaves_tile = 2.5;
uniform float gravel_tile = 2.5;
uniform vec3 tint = vec3(0.55, 0.52, 0.48);

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = world_pos.xz;
	vec2 uv_floor = p / floor_tile;
	// A second, rotated and bigger copy hides the repeating pattern.
	vec2 uv_floor2 = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * p / (floor_tile * 2.3);
	float n_big = texture(patch_noise, p / 60.0).r;
	float n_small = texture(patch_noise, p / 9.0).r;

	vec3 a_floor = mix(texture(floor_albedo, uv_floor).rgb, texture(floor_albedo, uv_floor2).rgb, 0.35);
	vec3 n_floor = texture(floor_normal, uv_floor).rgb;
	vec3 o_floor = texture(floor_orm, uv_floor).rgb;

	vec2 uv_leaves = p / leaves_tile;
	vec3 a_leaves = texture(leaves_albedo, uv_leaves).rgb;
	vec3 n_leaves = texture(leaves_normal, uv_leaves).rgb;
	vec3 o_leaves = texture(leaves_orm, uv_leaves).rgb;

	vec2 uv_gravel = p / gravel_tile;
	vec3 a_gravel = texture(gravel_albedo, uv_gravel).rgb;
	vec3 n_gravel = texture(gravel_normal, uv_gravel).rgb;
	vec3 o_gravel = texture(gravel_orm, uv_gravel).rgb;

	// Leaf patches where the noise is high.
	float leaf_amount = smoothstep(0.45, 0.65, n_big * 0.7 + n_small * 0.3);
	vec3 albedo = mix(a_floor, a_leaves, leaf_amount);
	vec3 nrm = mix(n_floor, n_leaves, leaf_amount);
	vec3 orm = mix(o_floor, o_leaves, leaf_amount);

	// Gravel path from the mask, with a ragged edge from the small noise.
	vec2 mask_uv = (p - mask_origin) / mask_size;
	float path = texture(path_mask, mask_uv).r;
	path = smoothstep(0.35, 0.65, path + (n_small - 0.5) * 0.35);
	albedo = mix(albedo, a_gravel, path);
	nrm = mix(nrm, n_gravel, path);
	orm = mix(orm, o_gravel, path);

	// Large light/dark variation, like damp and dry ground.
	albedo *= tint * mix(0.75, 1.15, n_big);
	ALBEDO = albedo;
	NORMAL_MAP = nrm;
	AO = orm.r;
	ROUGHNESS = orm.g;
	METALLIC = 0.0;
	SPECULAR = 0.3;
}
