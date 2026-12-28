// PS1 render (M16 iteration 3, D-060): the console's drawing rules for every surface, after the
// PlayStation GPU as described in docs/PSX_Visuals.md.
// - Vertices snap to whole pixels of the console picture (no sub-pixel precision): wobble.
// - Textures are interpolated across the screen without perspective correction (affine): they
//   warp on big polygons, which is why large surfaces are cut into smaller ones (PsxLook).
// - No texture filtering (nearest texel, no mipmaps) on small 15-bit textures (PsxLook).
// - Light is worked out per vertex (ambient + one sun, Lambert, as the GTE did) and multiplied
//   into the texture (modulation); fog is a depth cue per vertex towards the haze colour.
// - Colour is reduced to 15 bits (5 per channel) with Sony's 4x4 dither, while drawing, in sRGB;
//   only shaded/modulated polygons are dithered (a flat colour stays flat).
// Settings come from global shader values set by PsxLook.set_scene().
//
// HD console (M16 iteration 4, D-061; #define PSX_HD before including): the same scene and lighting
// as the console drew them, upscaled the way an emulator renders them at high resolution: full screen
// resolution, sub-pixel vertex precision (no wobble), perspective-correct textures at full detail with
// smooth filtering, true colour (no 15-bit reduction, no dither).

#ifdef PSX_HD
#define PSX_FILTER filter_linear_mipmap_anisotropic
const float PSX_HD_CONTRAST = 1.08;
const float PSX_HD_SATURATION = 1.15;
#else
#define PSX_FILTER filter_nearest
#endif

global uniform float psx_lines;
global uniform vec3 psx_sun_dir;
global uniform vec3 psx_sun_color;
global uniform vec3 psx_ambient;
global uniform vec3 psx_fog_color;
global uniform vec2 psx_fog_range;

const int PSX_DITHER[16] = int[](-4, 0, -3, 1, 2, -2, 3, -1, -3, 1, -4, 0, 3, -1, 2, -2);

vec3 psx_to_linear(vec3 c) {
	return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(0.04045, c));
}

vec3 psx_from_linear(vec3 c) {
	c = max(c, vec3(0.0));
	return mix(c * 12.92, 1.055 * pow(c, vec3(1.0 / 2.4)) - 0.055, step(0.0031308, c));
}

// Linear colour in, linear colour out: dithered (before rounding) and reduced to 5 bits per
// channel in sRGB, as the console's framebuffer stored it.
vec3 psx_output(vec3 lin, vec2 fragcoord, bool dither) {
#ifdef PSX_HD
	// The punchier colour of the console's output on a TV, kept in the high-resolution picture.
	vec3 g = psx_from_linear(lin);
	g = (g - 0.5) * PSX_HD_CONTRAST + 0.5;
	g = mix(vec3(dot(g, vec3(0.299, 0.587, 0.114))), g, PSX_HD_SATURATION);
	return psx_to_linear(clamp(g, 0.0, 1.0));
#endif
	vec3 c = psx_from_linear(lin);
	if (dither) {
		ivec2 p = ivec2(fragcoord) % ivec2(4);
		c += vec3(float(PSX_DITHER[p.y * 4 + p.x]) / 255.0);
	}
	c = round(clamp(c, 0.0, 1.0) * 31.0) / 31.0;
	return psx_to_linear(c);
}

// Clip-space position snapped to whole pixels of the console picture (psx_lines tall).
vec4 psx_snap(vec4 clip, vec2 viewport) {
#ifdef PSX_HD
	return clip;
#endif
	if (psx_lines <= 0.0 || clip.w < 0.2 || clip.w > 400.0 || any(greaterThan(abs(clip.xy), vec2(clip.w * 1.5)))) {
		return clip;
	}
	vec2 res = vec2(floor(psx_lines * viewport.x / viewport.y), psx_lines);
	vec2 px = (clip.xy / clip.w * 0.5 + 0.5) * res;
	clip.xy = (round(px) / res * 2.0 - 1.0) * clip.w;
	return clip;
}

// Weight for texture coordinates: the clip w (affine mapping) or 1 (perspective-correct, HD).
float psx_affine_w(float w) {
#ifdef PSX_HD
	return 1.0;
#else
	return max(w, 0.5);
#endif
}

// Writing the surface colour. PS1 look: unshaded, the console-lit colour is the output. HD look:
// the console-lit colour is emitted and the surface also takes local lights (headlights, flashes,
// hazard lamps) through light(); the sun and ambient stay in the console lighting.
#ifdef PSX_HD
#define PSX_WRITE(base, lit, fogf) ALBEDO = (base) * (1.0 - (fogf)); EMISSION = psx_output(lit, FRAGCOORD.xy, true); ROUGHNESS = 1.0; SPECULAR = 0.0; METALLIC = 0.0;

void light() {
	if (!LIGHT_IS_DIRECTIONAL) {
		DIFFUSE_LIGHT += clamp(dot(NORMAL, LIGHT), 0.0, 1.0) * ATTENUATION * LIGHT_COLOR / PI;
	}
}
#else
#define PSX_WRITE(base, lit, fogf) ALBEDO = psx_output(lit, FRAGCOORD.xy, true);
#endif

// Per-vertex light (world normal): ambient plus the sun, Lambert, clamped as the GTE saturates.
vec3 psx_light(vec3 world_normal) {
	return psx_ambient + clamp(dot(world_normal, psx_sun_dir), 0.0, 1.0) * psx_sun_color;
}

// Depth cue 0..1 between the fog planes, with the GTE's 12-bit precision.
float psx_fog(float dist) {
	float f = clamp((dist - psx_fog_range.x) / max(psx_fog_range.y - psx_fog_range.x, 1.0), 0.0, 1.0);
	return floor(f * 4096.0) / 4096.0;
}
