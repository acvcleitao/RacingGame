shader_type canvas_item;

// PS1-era picture for the 3D view (D-051): drawn under the HUD and menus, it shows the rendered
// scene at a console resolution (480 lines Sharp / 240 Classic, D-054; square pixels, no smoothing) in 15-bit colour (32
// levels per channel) with the 4×4 ordered dither those consoles used to hide the banding.

uniform sampler2D screen : hint_screen_texture, filter_nearest;
uniform float lines = 240.0;
uniform float levels = 32.0;
uniform float dither_amount = 1.0;

const float BAYER[16] = float[](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);

void fragment() {
	vec2 vp = 1.0 / SCREEN_PIXEL_SIZE;
	vec2 res = vec2(floor(lines * vp.x / vp.y), lines);
	vec2 cell = floor(SCREEN_UV * res);
	vec3 c = texture(screen, (cell + 0.5) / res).rgb;
	int bi = int(mod(cell.x, 4.0)) + int(mod(cell.y, 4.0)) * 4;
	float d = (BAYER[bi] / 16.0 - 0.47) * dither_amount;
	c = clamp(floor(c * (levels - 1.0) + 0.5 + d) / (levels - 1.0), 0.0, 1.0);
	COLOR = vec4(c, 1.0);
}
