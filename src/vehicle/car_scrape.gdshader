shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, unshaded;

// Scrape marks drawn over a car's paint (M11 rework, D-046). Every scrape is a band from a to b on
// the side of the body facing n (all car-local): a bundle of fine parallel scratches along the band,
// broken up along their length. Light scrapes only scuff the clear coat (paint goes paler), hard
// ones cut down to bare metal. One overlay material per car; scrapes come from real contacts.
// Windows crack from the point nearest the hit (radial cracks and a spider web that spread as the
// crack level rises); side and rear windows shatter into a dark hole with crumbs left round it,
// the laminated windscreen crazes all over. Smashed lamps show a dark, jagged, broken lens (D-048).

global uniform float ps1_snap;
const int MAX_SCRAPES = 24;
uniform sampler2D atlas : source_color, filter_nearest_mipmap;
uniform int scrape_count = 0;
uniform vec4 scr_a[MAX_SCRAPES]; // xyz start, w half-width
uniform vec4 scr_b[MAX_SCRAPES]; // xyz end, w strength 0..1
uniform vec4 scr_n[MAX_SCRAPES]; // xyz outward normal, w seed
uniform vec4 glass_c[4]; // windscreen, rear, left, right: xyz crack centre, w crack level (1 = shattered)
uniform vec4 glass_n[4]; // xyz window normal
uniform vec4 lamp_c[4];  // FL, FR, RL, RR lamp centre, w damage (>= 0.5 smashed)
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

float hash2(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

// Crack lines (0..1) around centre c in the plane with normal nz, spreading with level lv.
float cracks(vec3 p, vec3 c, vec3 nz, float lv, float seed) {
	vec3 t1 = normalize(cross(nz, abs(nz.y) > 0.9 ? vec3(1.0, 0.0, 0.0) : vec3(0.0, 1.0, 0.0)));
	vec3 t2 = cross(nz, t1);
	vec3 rel = p - c;
	vec2 q = vec2(dot(rel, t1), dot(rel, t2));
	float r = length(q);
	float reach = 0.12 + lv * 1.3;
	if (r > reach) {
		return 0.0;
	}
	float ang = atan(q.y, q.x);
	float n_rad = 13.0;
	float s = ang / 6.2831853 * n_rad + seed;
	float jag = (vnoise(r * 16.0 + floor(s) * 7.3) - 0.5) * 0.45;
	float sj = s + jag;
	float cell = floor(sj + 0.5);
	float d_rad = abs(sj - cell) * r * 6.2831853 / n_rad;
	float len = reach * (0.45 + 0.55 * hash1(cell + seed * 3.0));
	float fw = fwidth(d_rad) + 0.0015;
	float radial = (1.0 - smoothstep(0.003, 0.003 + fw, d_rad)) * step(r, len);
	// Rings between the radial cracks (the spider web), denser near the centre.
	float rr = pow(r, 0.8) * 16.0;
	float ring_id = floor(rr + vnoise(ang * 4.0 + seed) * 0.6);
	float d_ring = abs(fract(rr + vnoise(ang * 4.0 + seed) * 0.6) - 0.5) * 2.0;
	float fr = fwidth(rr) * 2.0 + 0.02;
	float ring = (1.0 - smoothstep(1.0 - fr * 2.0, 1.0, d_ring)) * step(0.5, hash2(vec2(ring_id, floor(sj)))) * step(r, reach * 0.7);
	float core = 1.0 - smoothstep(0.02 + lv * 0.03, 0.04 + lv * 0.05, r);
	return max(max(radial, ring * 0.8), core * 0.9);
}

void vertex() {
	obj = VERTEX;
	obj_n = NORMAL;
	// PS1 wobble (D-051): vertices snap to a coarse screen grid (ps1_snap rows per half screen).
	// Always written: once a shader sets POSITION, a vertex left without one is lost.
	vec4 clip = PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0));
	if (ps1_snap > 0.0 && clip.w > 0.2 && clip.w < 250.0 && all(lessThan(abs(clip.xy), vec2(clip.w * 1.5)))) {
		vec2 grid = vec2(ps1_snap * VIEWPORT_SIZE.x / VIEWPORT_SIZE.y, ps1_snap);
		clip.xy = round(clip.xy / clip.w * grid) / grid * clip.w;
	}
	POSITION = clip;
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
	float a_s = max(metal, scuff * 0.85) * paint;
	vec3 pale = mix(paint_color.rgb, vec3(0.8, 0.8, 0.78), 0.4);
	vec3 col_s = mix(pale, vec3(0.86, 0.87, 0.9), metal);
	// Glass: cracked, crazed or shattered windows.
	float tex_a = texture(atlas, UV).a;
	float is_glass = smoothstep(0.28, 0.32, tex_a) * (1.0 - smoothstep(0.46, 0.5, tex_a));
	vec3 nrm = normalize(obj_n);
	vec3 col_g = vec3(0.0);
	float a_g = 0.0;
	if (is_glass > 0.5) {
		for (int z = 0; z < 4; z++) {
			float lv = glass_c[z].w;
			if (lv <= 0.0 || dot(nrm, glass_n[z].xyz) < 0.5) {
				continue;
			}
			float seed = float(z) * 1.37;
			float cr = cracks(obj, glass_c[z].xyz, glass_n[z].xyz, lv, seed);
			if (lv >= 1.0) {
				if (z == 0) {
					// Laminated windscreen: crazed all over and milky, still in place.
					vec2 g = obj.xz * 22.0 + obj.y * 9.0;
					vec2 gi = floor(g);
					vec2 gf = fract(g + (vec2(hash2(gi), hash2(gi + 3.1)) - 0.5) * 0.6);
					float craze = 1.0 - smoothstep(0.0, 0.08 + fwidth(g.x) * 1.5, min(min(gf.x, 1.0 - gf.x), min(gf.y, 1.0 - gf.y)));
					float a = max(cr, craze * 0.7);
					col_g = mix(vec3(0.75, 0.78, 0.8), vec3(0.92, 0.94, 0.95), a);
					a_g = max(a_g, 0.35 + a * 0.55);
				} else {
					// Tempered side/rear glass: gone, a dark hole with crumbs clinging on.
					float crumbs = step(0.86, hash2(floor(obj.zy * 90.0 + obj.x * 40.0)));
					col_g = mix(vec3(0.02, 0.02, 0.025), vec3(0.8, 0.85, 0.88), crumbs);
					a_g = max(a_g, 0.93);
				}
			} else if (cr > 0.01) {
				col_g = vec3(0.88, 0.9, 0.92);
				a_g = max(a_g, cr * (0.55 + 0.35 * lv));
			}
		}
	}
	// Smashed lamps: a dark jagged hole in the lens with a few shards left in its rim.
	for (int i = 0; i < 4; i++) {
		float lv = lamp_c[i].w;
		if (lv < 0.25) {
			continue;
		}
		vec3 d = obj - lamp_c[i].xyz;
		float facing = lamp_c[i].z < 0.0 ? -nrm.z : nrm.z;
		if (facing < 0.25 || abs(d.z) > 0.3) {
			continue;
		}
		float e = length(vec2(d.x / 0.19, d.y / 0.075));
		float edge = 0.55 + 0.45 * clamp((lv - 0.25) * 2.0, 0.0, 1.0) + (vnoise(atan(d.y, d.x) * 5.0 + float(i) * 3.0) - 0.5) * 0.35;
		if (e < edge) {
			float shard = step(0.72, hash2(floor(vec2(atan(d.y, d.x) * 4.0, e * 5.0)))) * step(edge * 0.7, e);
			float cr = cracks(obj, lamp_c[i].xyz, vec3(0.0, 0.0, sign(lamp_c[i].z)), 0.2, float(i));
			vec3 lens = i < 2 ? vec3(0.85, 0.85, 0.8) : vec3(0.6, 0.06, 0.05);
			col_g = mix(vec3(0.03), lens, max(shard, cr * 0.6));
			a_g = max(a_g, lv >= 0.5 ? 0.95 : 0.5 + cr * 0.4);
		}
	}
	float a_total = a_s + a_g * (1.0 - a_s);
	if (a_total < 0.01) {
		discard;
	}
	vec3 col = (col_s * a_s * (1.0 - a_g) + col_g * a_g) / max(a_s * (1.0 - a_g) + a_g, 0.001);
	ALBEDO = col * shade * 0.85;
	ALPHA = a_total;
}
