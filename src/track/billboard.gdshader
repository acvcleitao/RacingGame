shader_type spatial;
render_mode cull_disabled, world_vertex_coords, unshaded, shadows_disabled;

// Old-school sprite scenery: a flat painted image that turns around its vertical axis to face the
// camera. Used with a MultiMesh whose instance transforms hold only position and scale.

uniform sampler2D sprite : source_color, filter_nearest_mipmap;
uniform vec3 tint : source_color = vec3(1.0);

varying vec3 instance_tint;

void vertex() {
	vec3 origin = MODEL_MATRIX[3].xyz;
	vec3 local = VERTEX - origin;
	vec3 to_cam = INV_VIEW_MATRIX[3].xyz - origin;
	to_cam.y = 0.0;
	to_cam = length(to_cam) > 0.001 ? normalize(to_cam) : vec3(0.0, 0.0, 1.0);
	vec3 right = vec3(to_cam.z, 0.0, -to_cam.x);
	VERTEX = origin + right * local.x + vec3(0.0, local.y, 0.0);
	NORMAL = to_cam;
	instance_tint = COLOR.rgb;
}

void fragment() {
	vec4 t = texture(sprite, UV);
	ALBEDO = t.rgb * tint * instance_tint;
	ALPHA = t.a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
}
