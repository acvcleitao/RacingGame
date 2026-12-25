shader_type canvas_item;

// Subtle CRT television look applied over the whole screen.

uniform sampler2D screen : hint_screen_texture, filter_linear_mipmap;
uniform float curvature : hint_range(0.0, 0.2) = 0.018;
uniform float scanline_count = 240.0;
uniform float scanline_strength : hint_range(0.0, 1.0) = 0.16;
uniform float mask_strength : hint_range(0.0, 1.0) = 0.06;
uniform float aberration_px : hint_range(0.0, 4.0) = 0.7;
uniform float vignette : hint_range(0.0, 1.0) = 0.22;
uniform float brightness = 1.07;

vec2 bend(vec2 uv) {
	vec2 c = uv * 2.0 - 1.0;
	c *= 1.0 + curvature * dot(c.yx, c.yx);
	return c * 0.5 + 0.5;
}

void fragment() {
	vec2 uv = bend(SCREEN_UV);
	if (uv.x < 0.0 || uv.x > 1.0 || uv.y < 0.0 || uv.y > 1.0) {
		COLOR = vec4(0.0, 0.0, 0.0, 1.0);
	} else {
		vec2 shift = vec2(aberration_px * SCREEN_PIXEL_SIZE.x, 0.0);
		vec3 col;
		col.r = texture(screen, uv + shift).r;
		col.g = texture(screen, uv).g;
		col.b = texture(screen, uv - shift).b;

		float line = 0.5 + 0.5 * cos(uv.y * scanline_count * 6.28318);
		col *= 1.0 - scanline_strength * line * (1.0 - 0.5 * dot(col, vec3(0.33)));

		int column = int(FRAGCOORD.x) % 3;
		vec3 mask = vec3(column == 0 ? 1.0 : 0.0, column == 1 ? 1.0 : 0.0, column == 2 ? 1.0 : 0.0);
		col *= mix(vec3(1.0), mask * 1.5 + 0.25, mask_strength);

		vec2 v = uv * (1.0 - uv);
		col *= mix(1.0, clamp(pow(v.x * v.y * 16.0, 0.25), 0.0, 1.0), vignette);
		COLOR = vec4(col * brightness, 1.0);
	}
}
