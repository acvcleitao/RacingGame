shader_type canvas_item;

// PS1-era picture for the 3D view (D-051): drawn under the HUD and menus, it shows the rendered
// scene at a console resolution (480 lines Sharp / 240 Classic, D-054) in 15-bit colour (32 levels per
// channel) with the 4×4 ordered dither those consoles used to hide the banding.
// TV softness (D-059): instead of hard square pixels, each console pixel is blended into its
// neighbours like a period TV picture (wider across than down, as a composite signal smears along
// the line), which also melts the dither into smooth gradients.

uniform sampler2D screen : hint_screen_texture, filter_nearest;
uniform float lines = 240.0;
uniform float levels = 32.0;
uniform float dither_amount = 1.0;
uniform float soft = 0.0;

const float BAYER[16] = float[](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);

vec3 console_pixel(vec2 cell, vec2 res) {
	vec3 c = texture(screen, (cell + 0.5) / res).rgb;
	int bi = int(mod(cell.x, 4.0)) + int(mod(cell.y, 4.0)) * 4;
	float d = (BAYER[bi] / 16.0 - 0.47) * dither_amount;
	return clamp(floor(c * (levels - 1.0) + 0.5 + d) / (levels - 1.0), 0.0, 1.0);
}

void fragment() {
	vec2 vp = 1.0 / SCREEN_PIXEL_SIZE;
	vec2 res = vec2(floor(lines * vp.x / vp.y), lines);
	vec2 cell = floor(SCREEN_UV * res);
	vec3 c = console_pixel(cell, res);
	if (soft > 0.0) {
		vec2 p = SCREEN_UV * res - 0.5;
		vec2 base = floor(p);
		vec2 f = p - base;
		vec3 sum = vec3(0.0);
		float wsum = 0.0;
		for (int j = 0; j <= 1; j++) {
			float dy = float(j) - f.y;
			float wy = exp(-dy * dy / (2.0 * 0.42 * 0.42));
			for (int i = -1; i <= 2; i++) {
				float dx = float(i) - f.x;
				float w = wy * exp(-dx * dx / (2.0 * 0.62 * 0.62));
				sum += console_pixel(base + vec2(float(i), float(j)), res) * w;
				wsum += w;
			}
		}
		c = mix(c, sum / wsum, soft);
	}
	COLOR = vec4(c, 1.0);
}
