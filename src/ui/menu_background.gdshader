shader_type canvas_item;

// Menu backdrop: dark blue gradient, a scrolling perspective grid towards a horizon glow, and two
// slanted livery stripes (red and yellow) across the lower left.

void fragment() {
	vec2 uv = UV;
	vec3 top = vec3(0.03, 0.04, 0.12);
	vec3 mid = vec3(0.10, 0.08, 0.26);
	float horizon = 0.62;
	vec3 col = mix(top, mid, smoothstep(0.0, horizon, uv.y));
	col += vec3(0.35, 0.15, 0.35) * exp(-abs(uv.y - horizon) * 22.0) * 0.5;
	if (uv.y > horizon) {
		float depth = (uv.y - horizon) / (1.0 - horizon);
		float z = 1.0 / max(depth, 0.02);
		float gx = (uv.x - 0.5) * z * 2.4;
		float gz = z * 0.9 + TIME * 1.2;
		float line_x = smoothstep(0.06 * z, 0.0, abs(fract(gx) - 0.5) - 0.47);
		float line_z = smoothstep(0.08 * z, 0.0, abs(fract(gz) - 0.5) - 0.46);
		float grid = max(line_x, line_z) * smoothstep(0.0, 0.25, depth);
		col = mix(vec3(0.04, 0.03, 0.1), col, 0.4);
		col += vec3(0.2, 0.35, 0.9) * grid * 0.35;
	}
	float d = uv.x * 1.0 + uv.y * 0.55;
	float stripe_r = step(0.62, d) * step(d, 0.66);
	float stripe_y = step(0.675, d) * step(d, 0.695);
	float fade = smoothstep(0.35, 1.0, uv.y) * smoothstep(0.75, 0.2, uv.x);
	col = mix(col, vec3(0.85, 0.16, 0.2), stripe_r * fade * 0.55);
	col = mix(col, vec3(1.0, 0.82, 0.15), stripe_y * fade * 0.55);
	COLOR = vec4(col, 1.0);
}
