shader_type spatial;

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

// Damage per zone (front, rear, left, right; 0..1), set on the body only (M11, D-044): panels are
// pushed in, the paint is scratched down to grey primer and loses its shine.
instance uniform vec4 damage = vec4(0.0);
varying vec3 obj;
varying float dmg;

// Paint finish: 0 = satin, 1 = freshly waxed.
uniform float gloss : hint_range(0.0, 1.0) = 0.7;
// Overall reflection strength (scale down for night tracks).
uniform float reflection : hint_range(0.0, 2.0) = 1.0;
// Blur (mip level) of the reflection on paint, glass and chrome.
uniform float paint_blur : hint_range(0.0, 8.0) = 3.0;
uniform float glass_blur : hint_range(0.0, 8.0) = 1.0;
// The road and grass below the car: reflections facing down see this instead of the panorama ground.
uniform vec3 road_reflection : source_color = vec3(0.16, 0.16, 0.17);
// Night tracks: the nearest neon signs and lamps (world position, w = brightness) and their colours,
// reflected as moving glints on paint, glass and chrome and as a soft coloured spill on the body.
const int MAX_GLINTS = 12;
uniform int glint_count = 0;
uniform vec4 glint_pos[MAX_GLINTS];
uniform vec4 glint_col[MAX_GLINTS];

// Linear value of the nominal body grey (sRGB 200) so nominal shading shows the exact paint colour.
const float NOMINAL = 0.578;

vec3 environment(vec3 r, float lod) {
	float u = atan(r.x, -r.z) / 6.2831853 + 0.5;
	float v = acos(clamp(r.y, -1.0, 1.0)) / 3.1415927;
	vec3 c = textureLod(env_map, vec2(u, v), lod).rgb;
	return mix(c, road_reflection, smoothstep(0.02, -0.15, r.y) * 0.7);
}

float hash3(vec3 p) {
	return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453);
}

void vertex() {
	obj = VERTEX;
	float zf = smoothstep(-0.6, -2.0, VERTEX.z);
	float zr = smoothstep(0.6, 2.0, VERTEX.z);
	float xl = smoothstep(0.25, 0.85, -VERTEX.x);
	float xr = smoothstep(0.25, 0.85, VERTEX.x);
	vec4 w = damage * vec4(zf, zr, xl, xr);
	dmg = clamp(w.x + w.y + w.z + w.w, 0.0, 1.0);
	if (dmg > 0.0) {
		// Same displacement for every copy of a vertex (no cracks at hard edges): inwards from the
		// hit side, a little sag, varied per spot.
		float n = 0.35 + 0.65 * hash3(floor(VERTEX * 3.0));
		VERTEX += vec3(w.z - w.w, -0.35 * dmg, w.x - w.y) * 0.16 * n;
	}
}

void fragment() {
	vec4 t = texture(atlas, UV);
	float paint = smoothstep(0.82, 0.95, t.a);
	float trim = smoothstep(0.5, 0.58, t.a) * (1.0 - paint);
	float glass = smoothstep(0.28, 0.34, t.a) * (1.0 - paint - trim);
	vec3 col = t.rgb;
	col = mix(col, clamp(t.rgb / NOMINAL * paint_color.rgb, 0.0, 1.0), paint);
	col = mix(col, clamp(t.rgb / NOMINAL * trim_color.rgb, 0.0, 1.0), trim);
	float dmg_paint = 0.0;
	if (dmg > 0.01) {
		// thin horizontal scuffs, denser where the hit was harder, and dull grime
		float scr = hash3(floor(obj * vec3(12.0, 70.0, 1.6)));
		float scratches = step(1.0 - smoothstep(0.2, 1.0, dmg) * 0.12, scr);
		col = mix(col, vec3(0.55, 0.55, 0.53), scratches * (paint + trim) * 0.7);
		col *= 1.0 - dmg * 0.18 * (paint + trim);
		dmg_paint = dmg;
	}

	vec3 n_w = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec3 v_w = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	vec3 r = reflect(-v_w, n_w);
	float fres = pow(1.0 - clamp(dot(n_w, v_w), 0.0, 1.0), 4.0);

	float k_paint = paint * (0.05 + fres * 0.55) * gloss * (1.0 - dmg_paint * 0.7);
	float k_glass = glass * (0.3 + fres * 0.6);
	float k_trim = trim * (0.35 + fres * 0.3);
	float k = (k_paint + k_glass + k_trim) * reflection;
	vec3 env = environment(r, paint_blur) * (k_paint * reflection)
		+ environment(r, glass_blur) * ((k_glass + k_trim) * reflection);
	if (glint_count > 0) {
		// Small, sharp highlights only (no coloured wash), so the paint keeps its own colour.
		vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
		float sharp = mix(mix(160.0, 420.0, gloss), 700.0, clamp(glass + trim, 0.0, 1.0));
		float spec_k = paint * (0.15 + fres * 0.6) * gloss + glass * 0.9 + trim * 0.8;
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
	ROUGHNESS = mix(0.85, mix(0.65, 0.35, gloss), paint) - trim * 0.4 - glass * 0.5;
	METALLIC = 0.0;
	SPECULAR = 0.2 + paint * 0.25 * gloss + glass * 0.2;
	EMISSION = env * shade;
}
