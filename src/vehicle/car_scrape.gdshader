shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, unshaded;

// Scrape marks drawn over a car's paint (M11 rework, D-046). Every scrape is a band from a to b on
// the side of the body facing n (all car-local): a bundle of fine parallel scratches along the band,
// broken up along their length. Light scrapes only scuff the clear coat (paint goes paler), hard
// ones cut down to bare metal. One overlay material per car; scrapes come from real contacts.

const int MAX_SCRAPES = 24;
uniform sampler2D atlas : source_color, filter_nearest_mipmap;
uniform int scrape_count = 0;
uniform vec4 scr_a[MAX_SCRAPES]; // xyz start, w half-width
uniform vec4 scr_b[MAX_SCRAPES]; // xyz end, w strength 0..1
uniform vec4 scr_n[MAX_SCRAPES]; // xyz outward normal, w seed
// Same instance uniforms, in the same order, as car_paint.gdshader (they share the instance).
instance uniform vec4 paint_color : source_color = vec4(0.62, 0.04, 0.07, 1.0);
instance uniform vec4 trim_color : source_color = vec4(0.85, 0.85, 0.88, 1.0);
instance uniform float shade = 1.0;
instance uniform float wear = 0.0;

varying vec3 obj;
varying vec3 obj_n;

float hash1(float x) {
	return fract(sin(x * 91.3458) * 47453.5453);
}

float vnoise(float x) {
	float i = floor(x);
	float f = fract(x);
	return mix(hash1(i), hash1(i + 1.0), f * f * (3.0 - 2.0 * f));
}

void vertex() {
	obj = VERTEX;
	obj_n = NORMAL;
}

void fragment() {
	float paint = smoothstep(0.5, 0.58, texture(atlas, UV).a);
	float metal = 0.0;
	float scuff = 0.0;
	for (int i = 0; i < MAX_SCRAPES; i++) {
		if (i >= scrape_count) {
			break;
		}
		vec3 a = scr_a[i].xyz;
		vec3 b = scr_b[i].xyz;
		vec3 n = scr_n[i].xyz;
		float face = dot(normalize(obj_n), n);
		if (face < 0.15) {
			continue;
		}
		vec3 ab = b - a;
		float len = length(ab);
		vec3 dir = len > 0.01 ? ab / len : normalize(cross(n, vec3(0.0, 1.0, 0.0)) + vec3(0.0, 0.001, 0.0));
		vec3 rel = obj - a;
		float along = clamp(dot(rel, dir), 0.0, len);
		vec3 d = rel - dir * along;
		float dn = dot(d, n);
		vec3 dt = d - n * dn;
		float w = scr_a[i].w;
		float across = length(dt);
		if (abs(dn) > 0.4 || across > w) {
			continue;
		}
		float side = dot(dt, normalize(cross(dir, n)));
		float seed = scr_n[i].w;
		float edge = 1.0 - smoothstep(w * 0.45, w, across);
		float ends = smoothstep(0.0, 0.12, along + 0.05) * smoothstep(0.0, 0.12, len - along + 0.05);
		// Fine scratch lines along the band, thin and of varied weight, broken up along their length.
		float u = side * 75.0 + seed * 37.0;
		float line_id = floor(u);
		float lw = hash1(line_id + seed);
		float thick = 0.25 + 0.35 * hash1(line_id * 1.7 + 3.0);
		float fw = fwidth(u);
		float line = (1.0 - smoothstep(thick - fw, thick + fw, abs(fract(u) - 0.5) * 2.0)) * step(0.4, lw);
		float run = smoothstep(0.4, 0.55, vnoise(dot(obj, dir) * 7.0 + line_id * 3.1));
		float s = scr_b[i].w;
		float mark = line * run * edge * ends * face;
		metal = max(metal, mark * smoothstep(0.35, 0.8, s) * step(0.8, lw));
		scuff = max(scuff, mark * (0.55 + s * 0.45));
		scuff = max(scuff, edge * ends * face * (0.08 + s * 0.15));
	}
	float a_total = max(metal, scuff * 0.85) * paint;
	if (a_total < 0.01) {
		discard;
	}
	vec3 pale = mix(paint_color.rgb, vec3(0.8, 0.8, 0.78), 0.4);
	vec3 col = mix(pale, vec3(0.86, 0.87, 0.9), metal);
	ALBEDO = col * shade * 0.85;
	ALPHA = a_total;
}
