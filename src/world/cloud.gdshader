shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled;

// Low-poly cloud puffs: every face is flat-shaded from its own normal (lit top, grey underside).

uniform vec3 top_color : source_color = vec3(1.0);
uniform vec3 under_color : source_color = vec3(0.72, 0.75, 0.8);

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 n = normalize(cross(dFdx(world_pos), dFdy(world_pos)));
	if (n.y < 0.0 && dot(n, world_pos - CAMERA_POSITION_WORLD) > 0.0) {
		n = -n;
	}
	float k = clamp(n.y * 0.5 + 0.5, 0.0, 1.0);
	ALBEDO = mix(under_color, top_color, k * k);
}
