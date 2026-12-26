shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

// Lamp flare: a soft glow with a star streak that always faces the camera and grows a little with
// distance so far lamps still sparkle. Used with a MultiMesh (instance colour = flare colour,
// instance scale = flare size).

uniform sampler2D flare : source_color, filter_linear;
uniform float intensity = 1.0;

varying vec3 tint;

void vertex() {
	vec3 origin = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float s = length(MODEL_MATRIX[0].xyz);
	float dist = length(INV_VIEW_MATRIX[3].xyz - origin);
	s *= clamp(dist * 0.018, 1.0, 3.5);
	vec3 right = INV_VIEW_MATRIX[0].xyz;
	vec3 up = INV_VIEW_MATRIX[1].xyz;
	vec3 world = origin + (right * VERTEX.x + up * VERTEX.y) * s + INV_VIEW_MATRIX[2].xyz * 0.6;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(world, 1.0);
	tint = COLOR.rgb;
}

void fragment() {
	ALBEDO = texture(flare, UV).rgb * tint * intensity;
}
