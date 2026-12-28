
// PS1 render (D-060) and HD console (D-061, PSX_HD) of the track surfaces: same parameters as ps1_surface.gdshader (PsxLook swaps
// the shader and gives it a small 15-bit texture), drawn by the console's rules (psx.gdshaderinc).

#include "res://src/visual/psx.gdshaderinc"

uniform sampler2D albedo_tex : source_color, PSX_FILTER, repeat_enable, hint_default_white;
uniform vec4 tint : source_color = vec4(1.0);
uniform float uv_scale = 0.125;
uniform bool use_vcol = true;
uniform float rough = 0.95;
uniform float spec = 0.25;
uniform bool use_uv = false;
uniform float saturation = 1.0;

varying vec3 aff_pos;
varying float aff_w;
varying flat vec3 tri_w;
varying vec3 v_light;
varying vec3 v_vcol;
// Fog distance per pixel: per-vertex fog smears haze across the very large outer terrain polygons.
varying vec3 v_world;

void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec3 tp = use_uv ? vec3(UV, 0.0) : wp * uv_scale * vec3(1.0, -1.0, 1.0);
	tri_w = abs(wn);
	tri_w /= dot(tri_w, vec3(1.0));
	vec4 clip = psx_snap(PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)), VIEWPORT_SIZE);
	POSITION = clip;
	float w = psx_affine_w(clip.w);
	aff_pos = tp * w;
	aff_w = w;
	vec3 vcol = use_vcol ? psx_to_linear(COLOR.rgb) : vec3(1.0);
	v_light = vcol * psx_light(wn);
	v_vcol = vcol;
	v_world = wp;
}

void fragment() {
	vec3 tp = aff_pos / aff_w;
	vec3 s;
	if (use_uv) {
		s = texture(albedo_tex, tp.xy).rgb;
	} else if (tri_w.y >= tri_w.x && tri_w.y >= tri_w.z) {
		// One projection per surface (no blending): a polygon has one texture mapping.
		s = texture(albedo_tex, tp.xz).rgb;
	} else if (tri_w.z >= tri_w.x) {
		s = texture(albedo_tex, tp.xy).rgb;
	} else {
		s = texture(albedo_tex, tp.zy * vec2(-1.0, 1.0)).rgb;
	}
	vec3 c = s * tint.rgb;
	c = mix(vec3(dot(c, vec3(0.2126, 0.7152, 0.0722))), c, saturation);
	vec3 base = c * v_vcol;
	c *= v_light;
	float fogf = psx_fog(distance(CAMERA_POSITION_WORLD, v_world));
	c = mix(c, psx_fog_color, fogf);
	PSX_WRITE(base, c, fogf)
}
