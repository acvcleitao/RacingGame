
// Car atlas shader. Texture alpha marks the material of each texel:
// 1.0 body paint (tinted by paint_color), ~0.63 trim/rims (tinted by trim_color),
// ~0.38 glass (glossy), low = matte (rubber, plastic, lights). RGB holds baked shading/detail.
// Reflections come from the track's sky panorama (env_map): the same sky, hills and tree line the
// player sees, blurred on the paint and sharper on glass and chrome, like the environment-mapped
// cars of late-90s console racers. A soft sun highlight comes from the scene light.

uniform sampler2D atlas : source_color, filter_nearest_mipmap;
uniform sampler2D env_map : source_color, hint_default_black, filter_linear_mipmap, repeat_enable;
instance uniform vec4 paint_color : source_color = vec4(0.62, 0.04, 0.07, 1.0);
instance uniform vec4 trim_color : source_color = vec4(0.85, 0.85, 0.88, 1.0);
// Light reaching the car: 1 in the open, lower in tunnels (period trick instead of real shadows).
instance uniform float shade = 1.0;

// Wear of the whole car (M11, D-046): dented, dirty paint loses its shine. Dents are in the mesh
// itself (CarDeform) and scrape marks are an overlay (car_scrape.gdshader).
instance uniform float wear = 0.0;

// Paint finish: 0 = satin, 1 = freshly waxed.
uniform float gloss : hint_range(0.0, 1.0) = 0.7;
#include "res://src/vehicle/car_finish.gdshaderinc"
// Rounded-flank trick for extruded bodies; 0 for lofted bodies, whose real curvature does the job.
uniform float flank_lean : hint_range(0.0, 1.0) = 1.0;
// Overall reflection strength (scale down for night tracks).
uniform float reflection : hint_range(0.0, 2.0) = 1.0;
// Blur (mip level) of the reflection on paint, glass and chrome.
uniform float paint_blur : hint_range(0.0, 8.0) = 2.0;
uniform float glass_blur : hint_range(0.0, 8.0) = 1.0;
// The road and grass below the car: reflections facing down see this instead of the panorama ground.
uniform vec3 road_reflection : source_color = vec3(0.16, 0.16, 0.17);
// Night tracks: the nearest neon signs and lamps (world position, w = brightness) and their colours,
// reflected as moving glints on paint, glass and chrome and as a soft coloured spill on the body.
const int MAX_GLINTS = 12;
uniform int glint_count = 0;
uniform vec4 glint_pos[MAX_GLINTS];
uniform vec4 glint_col[MAX_GLINTS];

global uniform float ps1_snap;

// Side texture band (CarModel.SIDE_RECT, SIDE_Y): v from 0 to SIDE_V covers heights SIDE_TOP down
// by SIDE_SPAN; the shoulder line sits at SHOULDER_Y (car-local metres).
const float SIDE_V = 0.3125;
const float SIDE_TOP = 1.12;
const float SIDE_SPAN = 1.38;
const float SHOULDER_Y = 0.42;

// Linear value of the nominal body grey (sRGB 200) so nominal shading shows the exact paint colour.
const float NOMINAL = 0.578;

vec3 environment(vec3 r, float lod) {
	float u = atan(r.x, -r.z) / 6.2831853 + 0.5;
	float v = acos(clamp(r.y, -1.0, 1.0)) / 3.1415927;
	vec3 c = textureLod(env_map, vec2(u, v), lod).rgb;
	return mix(c, road_reflection, smoothstep(0.02, -0.15, r.y) * 0.7);
}

void vertex() {
	// PS1 wobble (D-051): vertices snap to a coarse screen grid (ps1_snap rows per half screen).
	// Always written: once a shader sets POSITION, a vertex left without one is lost.
	vec4 clip = PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0));
	if (ps1_snap > 0.0 && clip.w > 0.2 && clip.w < 250.0 && all(lessThan(abs(clip.xy), vec2(clip.w * 1.5)))) {
		vec2 grid = vec2(ps1_snap * VIEWPORT_SIZE.x / VIEWPORT_SIZE.y, ps1_snap);
		clip.xy = round(clip.xy / clip.w * grid) / grid * clip.w;
	}
	POSITION = clip;
	v_local = VERTEX;
	v_lnormal = NORMAL;
}

void fragment() {
	vec4 t = texture(atlas, UV);
	float paint = smoothstep(0.82, 0.95, t.a);
	float trim = smoothstep(0.5, 0.58, t.a) * (1.0 - paint);
	float glass = smoothstep(0.28, 0.34, t.a) * (1.0 - paint - trim);
	vec3 col = t.rgb;
	col = mix(col, clamp(t.rgb / NOMINAL * paint_color.rgb, 0.0, 1.0), paint);
	col = mix(col, clamp(t.rgb / NOMINAL * trim_color.rgb, 0.0, 1.0), trim);
	col = finish_albedo(col, paint, clamp(t.rgb / NOMINAL, 0.0, 1.5));
	col = car_apply_decal(col, paint, clamp(t.rgb / NOMINAL, 0.0, 1.5));
	col *= 1.0 - wear * 0.15 * (paint + trim);

	vec3 n_w = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	// Rounded flanks (D-051): on the body sides (the side texture maps height linearly) the normal
	// leans up above the shoulder line and tucks under below it, so the flat panel reflects the sky
	// over a sharp horizon and the road beneath, and shades darker towards the sills.
	if (UV.y < SIDE_V && flank_lean > 0.0) {
		float y = SIDE_TOP - UV.y / SIDE_V * SIDE_SPAN;
		float d = y - SHOULDER_Y;
		float lean = mix(-0.12 - 0.6 * clamp(-d / 0.4, 0.0, 1.0), 0.22, smoothstep(-0.015, 0.015, d)) * flank_lean;
		n_w = normalize(n_w + vec3(0.0, lean, 0.0) * step(0.6, length(n_w.xz)));
		NORMAL = normalize((VIEW_MATRIX * vec4(n_w, 0.0)).xyz);
	}
	vec3 v_w = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	vec3 r = reflect(-v_w, n_w);
	float fres = pow(1.0 - clamp(dot(n_w, v_w), 0.0, 1.0), 4.0);
	// D-071: the paint finish.
	col = finish_sheen(col, paint, fres);
	float g = gloss * finish_gloss();

#ifdef GT2
	// M16 iteration 2 (D-057): simpler, period reflections.
	// D-059: a smooth, bright sheen of sky on the surfaces facing up (bonnet, roof, boot), fading
	// down the flanks, and near-black glass with a soft sky streak, as on the period racers' cars.
	float up = clamp(n_w.y, 0.0, 1.0);
	float k_paint = paint * (0.12 + fres * 0.45 + up * up * 0.5 + finish_reflect()) * g * (1.0 - wear * 0.6);
	float k_glass = glass * (0.22 + fres * 0.35);
	float k_trim = trim * (0.3 + fres * 0.2);
	float k = (k_paint + k_glass + k_trim) * reflection;
	vec3 env_p = environment(r, max(paint_blur, 4.5));
	vec3 env_g = environment(r, max(glass_blur, 2.5));
	col = mix(col, vec3(0.03, 0.035, 0.05), glass);
	vec3 env = env_p * (k_paint * reflection) + env_g * ((k_glass + k_trim) * reflection);
#else
	float k_paint = paint * (0.1 + fres * 0.6 + finish_reflect()) * g * (1.0 - wear * 0.6);
	float k_glass = glass * (0.3 + fres * 0.6);
	float k_trim = trim * (0.35 + fres * 0.3);
	float k = (k_paint + k_glass + k_trim) * reflection;
	vec3 env = environment(r, paint_blur) * (k_paint * reflection)
		+ environment(r, glass_blur) * ((k_glass + k_trim) * reflection);
#endif
	env += vec3(finish_sparkle(v_w)) * paint * reflection;
	if (glint_count > 0) {
		// Small, sharp highlights only (no coloured wash), so the paint keeps its own colour.
		vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
		float sharp = mix(mix(160.0, 420.0, g), 700.0, clamp(glass + trim, 0.0, 1.0));
		float spec_k = paint * (0.15 + fres * 0.6) * g + glass * 0.9 + trim * 0.8;
		vec3 glint = vec3(0.0);
		vec3 lamp = vec3(0.0);
		for (int i = 0; i < MAX_GLINTS; i++) {
			if (i >= glint_count) {
				break;
			}
			vec3 l = glint_pos[i].xyz - wp;
			float d = length(l);
			vec3 dir = l / max(d, 0.001);
			float fall = glint_pos[i].w / (1.0 + d * d * 0.003);
			float s = smoothstep(0.35, 1.0, pow(max(dot(r, dir), 0.0), sharp));
			glint += mix(glint_col[i].rgb, vec3(1.0), 0.35) * fall * s;
			// Street lamps light the body like the pool of light on the road below them.
			float reach = clamp(1.0 - d / 26.0, 0.0, 1.0);
			lamp += glint_col[i].rgb * glint_col[i].a * reach * reach * 1.6 * (0.4 + 0.6 * max(dot(n_w, dir), 0.0));
		}
		env += min(glint * spec_k, vec3(0.8)) + col * min(lamp, vec3(1.5)) * 0.9;
	}

	// What is reflected is not also diffusely lit (keeps bright sky reflections from washing out).
	ALBEDO = col * (1.0 - clamp(k, 0.0, 0.85)) * shade;
	ROUGHNESS = mix(0.85, mix(0.65, 0.35, g), paint) - trim * 0.4 - glass * 0.5;
	METALLIC = 0.0;
#ifdef GT2
	SPECULAR = 0.12 + paint * 0.1 * g;
	ROUGHNESS = mix(0.9, 0.6, paint * g);
#else
	SPECULAR = 0.2 + paint * 0.25 * g + glass * 0.2;
#endif
	EMISSION = env * shade;
}
