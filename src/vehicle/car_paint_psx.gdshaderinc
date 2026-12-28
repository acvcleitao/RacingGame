
// PS1 render (D-060) of the car atlas: same material channels as car_paint.gdshaderinc (alpha marks
// paint / trim / glass / matte), drawn by the console's rules (psx.gdshaderinc). The period sheen
// is a vertex effect, as a PS1 game would compute it: each vertex picks the sky colour it would
// reflect (zenith, horizon haze or road) and how strongly (surfaces facing up and grazing angles
// shine most); the GPU then blends it in over the paint and glass.

#include "res://src/visual/psx.gdshaderinc"

global uniform vec3 psx_sky;

uniform sampler2D atlas : source_color, PSX_FILTER;
uniform sampler2D env_map : source_color, hint_default_black, filter_linear_mipmap, repeat_enable;
uniform float gloss : hint_range(0.0, 1.0) = 0.7;
uniform float reflection : hint_range(0.0, 2.0) = 1.0;
uniform float flank_lean = 0.0;
uniform vec3 road_reflection : source_color = vec3(0.16, 0.16, 0.17);
instance uniform vec4 paint_color : source_color = vec4(0.62, 0.04, 0.07, 1.0);
instance uniform vec4 trim_color : source_color = vec4(0.85, 0.85, 0.88, 1.0);
instance uniform float shade = 1.0;
instance uniform float wear = 0.0;
#include "res://src/vehicle/car_finish.gdshaderinc"

const float NOMINAL = 0.578;

varying vec2 aff_uv;
varying float aff_w;
varying vec3 v_light;
varying vec3 v_sheen;
varying float v_k;
// Fog distance per pixel: per-vertex fog smears haze across the very large outer terrain polygons.
varying vec3 v_world;
varying vec3 v_normal;

// HD: the sky panorama the car reflects, per pixel (as an emulator's high-resolution render shows
// the period environment-map reflections clearly).
vec3 environment(vec3 r) {
	float u = atan(r.x, -r.z) / 6.2831853 + 0.5;
	float v = acos(clamp(r.y, -1.0, 1.0)) / 3.1415927;
	vec3 c = textureLod(env_map, vec2(u, v), 2.0).rgb;
	return mix(c, road_reflection, smoothstep(0.02, -0.15, r.y) * 0.75);
}

void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec4 clip = psx_snap(PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)), VIEWPORT_SIZE);
	POSITION = clip;
	float w = psx_affine_w(clip.w);
	aff_uv = UV * w;
	aff_w = w;
	v_light = psx_light(wn) * shade;
	vec3 v = normalize(CAMERA_POSITION_WORLD - wp);
	vec3 r = reflect(-v, wn);
	float fres = pow(1.0 - clamp(dot(wn, v), 0.0, 1.0), 4.0);
	float up = clamp(wn.y, 0.0, 1.0);
	vec3 sky = mix(psx_fog_color, psx_sky, smoothstep(0.0, 0.6, r.y));
	v_sheen = mix(sky, road_reflection, smoothstep(0.02, -0.2, r.y) * 0.8) * shade;
	v_k = clamp((0.12 + fres * 0.45 + up * up * 0.5) * gloss * reflection * (1.0 - wear * 0.6), 0.0, 0.85);
	v_world = wp;
	v_normal = wn;
	v_local = VERTEX;
	v_lnormal = NORMAL;
}

void fragment() {
	vec4 t = texture(atlas, aff_uv / aff_w);
	float paint = step(0.88, t.a);
	float trim = step(0.54, t.a) * (1.0 - paint);
	float glass = step(0.31, t.a) * (1.0 - paint - trim);
	vec3 col = t.rgb;
	col = mix(col, clamp(t.rgb / NOMINAL * paint_color.rgb, 0.0, 1.0), paint);
	col = mix(col, clamp(t.rgb / NOMINAL * trim_color.rgb, 0.0, 1.0), trim);
	col = finish_albedo(col, paint, clamp(t.rgb / NOMINAL, 0.0, 1.5));
	col = car_apply_decal(col, paint, clamp(t.rgb / NOMINAL, 0.0, 1.5));
	vec3 fv = normalize(CAMERA_POSITION_WORLD - v_world);
	col = finish_sheen(col, paint, pow(1.0 - clamp(dot(normalize(v_normal), fv), 0.0, 1.0), 4.0));
	col = mix(col, vec3(0.03, 0.035, 0.05), glass);
	col *= 1.0 - wear * 0.15 * (paint + trim);
	vec3 base = col;
	col *= v_light;
	float k = v_k * (paint * finish_gloss() + glass * 0.8 + trim * 0.6) + paint * finish_reflect() * 0.8;
#ifdef PSX_HD
	vec3 n = normalize(v_normal);
	vec3 vv = normalize(CAMERA_POSITION_WORLD - v_world);
	vec3 refl = environment(reflect(-vv, n)) * shade;
	col = mix(col, mix(v_sheen, refl, 0.7), clamp(k * 1.3, 0.0, 0.9));
#else
	col = mix(col, v_sheen, k);
#endif
	col += vec3(finish_sparkle(fv)) * paint * shade;
	float fogf = psx_fog(distance(CAMERA_POSITION_WORLD, v_world));
	col = mix(col, psx_fog_color, fogf);
	PSX_WRITE(base, col, fogf)
}
