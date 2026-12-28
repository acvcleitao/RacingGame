// PS1 render (D-060) for scenery built with standard materials (PsxLook copies their colour,
// texture, tiling, vertex colours and alpha cut-out here). Drawn by psx.gdshaderinc's rules.

#include "res://src/visual/psx.gdshaderinc"

uniform vec4 albedo_color : source_color = vec4(1.0);
uniform sampler2D albedo_tex : source_color, PSX_FILTER, repeat_enable, hint_default_white;
uniform bool use_tex = false;
uniform vec3 uv_scale = vec3(1.0);
uniform vec3 uv_offset = vec3(0.0);
uniform bool use_vcol = false;
uniform bool vcol_srgb = false;
uniform bool triplanar = false;
uniform float alpha_scissor = -1.0;

varying vec3 aff_pos;
varying float aff_w;
varying flat vec3 tri_w;
varying vec4 v_light;
varying vec3 v_vcol;
// Fog distance per pixel: per-vertex fog smears haze across the very large outer terrain polygons.
varying vec3 v_world;

void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec3 tp = triplanar ? wp * uv_scale + uv_offset : vec3(UV * uv_scale.xy + uv_offset.xy, 0.0);
	tri_w = abs(wn);
	vec4 clip = psx_snap(PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)), VIEWPORT_SIZE);
	POSITION = clip;
	float w = psx_affine_w(clip.w);
	aff_pos = tp * w;
	aff_w = w;
	vec4 vcol = use_vcol ? vec4(vcol_srgb ? psx_to_linear(COLOR.rgb) : COLOR.rgb, COLOR.a) : vec4(1.0);
	v_light = vec4(vcol.rgb * psx_light(wn), vcol.a);
	v_vcol = vcol.rgb;
	v_world = wp;
}

void fragment() {
	vec3 tp = aff_pos / aff_w;
	vec4 s = vec4(1.0);
	if (use_tex) {
		if (!triplanar) {
			s = texture(albedo_tex, tp.xy);
		} else if (tri_w.y >= tri_w.x && tri_w.y >= tri_w.z) {
			s = texture(albedo_tex, tp.xz);
		} else if (tri_w.z >= tri_w.x) {
			s = texture(albedo_tex, tp.xy * vec2(1.0, -1.0));
		} else {
			s = texture(albedo_tex, tp.zy * vec2(1.0, -1.0));
		}
	}
	vec4 c = s * albedo_color * vec4(1.0, 1.0, 1.0, v_light.a);
	if (alpha_scissor >= 0.0 && c.a < alpha_scissor) {
		discard;
	}
	vec3 rgb = c.rgb * v_light.rgb;
	float fogf = psx_fog(distance(CAMERA_POSITION_WORLD, v_world));
	rgb = mix(rgb, psx_fog_color, fogf);
	PSX_WRITE(c.rgb * v_vcol, rgb, fogf)
#ifdef PSX_BLEND
	ALPHA = c.a;
#endif
}
