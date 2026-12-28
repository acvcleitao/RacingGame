shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;

// Animated neon for the night city. UV.x is a per-element phase; UV.y picks the effect:
// 0 chasing marquee bulbs (soft), 1 slow pulse, 2..3 video screen (UV.y - 2 runs bottom to top).

void fragment() {
	vec3 c = pow(COLOR.rgb, vec3(2.2));
	float phase = UV.x;
	float on = 1.0;
	if (UV.y < 0.5) {
		// D-062: a soft chase instead of hard on/off blinking (read as camera flashes with glow).
		float t = fract(TIME * 1.4 + phase);
		on = 0.5 + 0.5 * smoothstep(0.0, 0.25, t) * (1.0 - smoothstep(0.55, 0.8, t));
	} else if (UV.y < 1.5) {
		on = 0.45 + 0.55 * (0.5 + 0.5 * sin(TIME * 3.0 + phase * 6.2832));
	} else {
		float v = UV.y - 2.0;
		float scene = floor(TIME * 0.25 + phase);
		float speed = 0.6 + mod(scene, 3.0) * 0.5;
		float bands = 0.5 + 0.5 * sin((v * (3.0 + mod(scene, 4.0)) - TIME * speed) * 6.2832);
		vec3 alt = vec3(c.b, c.r, c.g);
		c = mix(c, alt, step(0.5, fract(scene * 0.5)));
		on = 0.45 + 0.55 * bands;
	}
	ALBEDO = c * on;
}
