shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, shadows_disabled;

// Driving-line dashes: colour from the instance colour, plus a glow (instance custom data .r, 0..1)
// that pushes the red well past normal brightness so it stays vivid under the colour grade.

uniform float glow_gain = 4.0;

varying vec4 tint;
varying float glow;

void vertex() {
	tint = COLOR;
	glow = INSTANCE_CUSTOM.r;
}

void fragment() {
	// Boost red only, so the glow stays a vivid red instead of washing out to white.
	// Green and blue go slightly negative as it glows, which cancels the scene's desaturating colour
	// grade so the red reads as pure, bright red on screen.
	float r = tint.r * (1.0 + glow * glow_gain);
	vec3 col = vec3(r, tint.g * (1.0 - glow), tint.b * (1.0 - glow));
	col.gb -= vec2(0.1 * r * glow);
	ALBEDO = col;
	ALPHA = tint.a;
}
