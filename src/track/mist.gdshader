shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, shadows_disabled;

// Low banks of mist: soft translucent sprites that turn around their vertical axis to face the
// camera, fade out when the camera gets close (so driving through them never blanks the screen)
// and drift slowly sideways.

uniform sampler2D puff : source_color, filter_linear;
uniform vec3 color : source_color = vec3(0.85, 0.88, 0.86);
uniform float opacity = 0.32;

varying float fade;

void vertex() {
	vec3 origin = MODEL_MATRIX[3].xyz;
	float sx = length(MODEL_MATRIX[0].xyz);
	float sy = length(MODEL_MATRIX[1].xyz);
	origin.x += sin(TIME * 0.05 + origin.z * 0.01) * 4.0;
	vec3 to_cam = INV_VIEW_MATRIX[3].xyz - origin;
	float dist = length(to_cam);
	to_cam.y = 0.0;
	to_cam = length(to_cam) > 0.001 ? normalize(to_cam) : vec3(0.0, 0.0, 1.0);
	vec3 right = vec3(to_cam.z, 0.0, -to_cam.x);
	vec3 world = origin + right * VERTEX.x * sx + vec3(0.0, VERTEX.y * sy, 0.0);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(world, 1.0);
	fade = smoothstep(6.0, 30.0, dist);
}

void fragment() {
	ALBEDO = color;
	ALPHA = texture(puff, UV).r * opacity * fade;
}
