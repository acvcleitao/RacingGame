shader_type spatial;
render_mode cull_disabled;

// Crater lake: calm water in the lake's own colour (one lake blue, one green), slow stepped ripple
// bands, darker in the middle and a little sky colour at grazing angles.

uniform vec4 water : source_color = vec4(0.1, 0.32, 0.5, 1.0);
uniform vec4 sky : source_color = vec4(0.8, 0.88, 1.0, 1.0);
uniform vec2 centre = vec2(0.0);
uniform float radius = 200.0;

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float d = length(wpos.xz - centre) / radius;
	vec3 c = mix(water.rgb * 1.15, water.rgb * 0.7, clamp(d < 1.0 ? 1.0 - d : 0.0, 0.0, 1.0));
	float ripple = sin(wpos.x * 0.05 + TIME * 0.4 + sin(wpos.z * 0.04 + TIME * 0.2) * 2.0) * 0.5 + 0.5;
	c += vec3(0.03) * floor(ripple * 3.0) / 3.0;
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	c = mix(c, sky.rgb * 0.6, fres * 0.22);
	ALBEDO = c;
	ROUGHNESS = 0.45;
	SPECULAR = 0.12;
}
