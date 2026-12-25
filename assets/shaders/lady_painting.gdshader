// lady_painting.gdshader
// The portrait of a lady whose head comes out of the canvas.
//
// The painting is a flat grid of many small triangles. The vertex() part of a
// shader can MOVE the corners of those triangles, so we push her head out of
// the frame like a face pressing through cloth. shape_map says how far each
// spot goes: red = how much of the push, green = the shape of her face,
// blue = holes (her eyes and mouth), which sink in.
//
// lady_painting_scare.gd animates "push" and "horror".
shader_type spatial;
render_mode cull_disabled;

uniform sampler2D calm_picture : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D horror_picture : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D shape_map : filter_linear, repeat_disable;
uniform vec3 push = vec3(0.0);          // where her head goes, in metres (0 = flat painting)
uniform float horror : hint_range(0.0, 1.0) = 0.0;   // 0 = calm picture, 1 = the other one
uniform vec2 canvas_size = vec2(0.74, 1.02);          // the same size as the mesh, in metres
uniform float face_depth = 0.2;         // how much shape her face has, in metres

// How far one spot of the painting is moved.
vec3 moved(vec2 uv) {
	vec3 shape = textureLod(shape_map, uv, 0.0).rgb;
	float out_now = clamp(length(push) * 4.0, 0.0, 1.0);
	float depth = shape.g * shape.r * face_depth - shape.b * horror * 0.06;
	return push * shape.r + vec3(0.0, 0.0, depth * out_now);
}

void vertex() {
	vec3 here = moved(UV);
	// Look a tiny step to the right and up to find which way the surface faces
	// now, so the flashlight lights her nose and cheeks properly.
	float s = 0.012;
	vec3 right = vec3(s * canvas_size.x, 0.0, 0.0) + moved(UV + vec2(s, 0.0)) - here;
	vec3 up = vec3(0.0, s * canvas_size.y, 0.0) + moved(UV - vec2(0.0, s)) - here;
	NORMAL = normalize(cross(right, up));
	VERTEX += here;
}

void fragment() {
	ALBEDO = mix(texture(calm_picture, UV).rgb, texture(horror_picture, UV).rgb, horror);
	ROUGHNESS = 0.8;
	SPECULAR = 0.25;
}
