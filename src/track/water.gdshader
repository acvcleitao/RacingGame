shader_type spatial;
render_mode cull_disabled;

// Low-poly sea: shallow turquoise near the shore turning deep blue, stepped animated swell bands,
// a foam line along the beach and a little sky colour on the far water.

uniform vec4 shallow : source_color = vec4(0.12, 0.52, 0.6, 1.0);
uniform vec4 deep : source_color = vec4(0.04, 0.2, 0.4, 1.0);
uniform vec4 sky : source_color = vec4(0.8, 0.88, 1.0, 1.0);
uniform float shore_x = 0.0;

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float off = wpos.x - shore_x;
	vec3 c = mix(shallow.rgb, deep.rgb, clamp(off / 140.0, 0.0, 1.0));
	float swell = sin(wpos.x * 0.09 - TIME * 1.1 + sin(wpos.z * 0.035) * 2.2) * 0.5 + 0.5;
	swell = floor(swell * 4.0) / 4.0;
	c += vec3(0.05, 0.06, 0.07) * swell;
	c = mix(c, sky.rgb * 0.8, clamp((off - 300.0) / 1500.0, 0.0, 0.45));
	float foam_edge = 2.5 + sin(wpos.z * 0.12 + TIME * 1.4) * 1.5;
	float foam = 1.0 - smoothstep(foam_edge, foam_edge + 1.0, off);
	c = mix(c, vec3(0.92, 0.96, 1.0), foam * 0.85);
	ALBEDO = c;
	ROUGHNESS = 0.2;
	SPECULAR = 0.7;
}
