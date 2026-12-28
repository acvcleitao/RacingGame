// Paint finishes and decals (D-071), shared by car_paint.gdshaderinc and car_paint_psx.gdshaderinc.
// Decals are drawn in the car's own space (every body mesh keeps car-local vertices, also the hood,
// boot and mirrors), so one set of designs fits every body without repainting the atlases. They
// only cover body paint (atlas alpha), never glass, lamps, trim or tyres.

// 0 gloss · 1 metallic · 2 pearl · 3 matte · 4 chrome.
instance uniform float finish = 0.0;
// 0 none · 1 racing stripes · 2 number roundel · 3 stripes + number · 4 side band · 5 flames · 6 chequered roof.
instance uniform float decal = 0.0;
instance uniform vec4 decal_color : source_color = vec4(0.95, 0.95, 0.95, 1.0);
instance uniform float decal_number = 7.0;
// The body's bounding box in car space (xyz); front of the car is -z.
instance uniform vec4 body_lo = vec4(-0.85, 0.1, -2.2, 0.0);
instance uniform vec4 body_hi = vec4(0.85, 1.3, 2.2, 0.0);
// The car's own racing number (D-076), drawn on both doors so it reads right on each side:
// x number (-1 none), y style (0 roundel, 1 big outlined digits); colour of disc or digits.
instance uniform vec4 car_number = vec4(-1.0, 0.0, 0.0, 0.0);
instance uniform vec4 car_number_color : source_color = vec4(0.95, 0.95, 0.95, 1.0);

varying vec3 v_local;
varying vec3 v_lnormal;

float fin_hash(vec3 p) {
	return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719))) * 43758.5453);
}

// Smooth value noise (camo, tiger stripes, galaxy).
float fin_noise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = mix(mix(fin_hash(i), fin_hash(i + vec3(1, 0, 0)), f.x), mix(fin_hash(i + vec3(0, 1, 0)), fin_hash(i + vec3(1, 1, 0)), f.x), f.y);
	float b = mix(mix(fin_hash(i + vec3(0, 0, 1)), fin_hash(i + vec3(1, 0, 1)), f.x), mix(fin_hash(i + vec3(0, 1, 1)), fin_hash(i + vec3(1, 1, 1)), f.x), f.y);
	return mix(a, b, f.z);
}

// Seven-segment digit d at p in [0,1]² (y up); 1 on a lit segment.
float fin_digit(vec2 p, int d) {
	if (p.x < 0.0 || p.x > 1.0 || p.y < 0.0 || p.y > 1.0) {
		return 0.0;
	}
	// Segment bits a b c d e f g (a top, then clockwise, g middle).
	int bits[10] = {63, 6, 91, 79, 102, 109, 125, 7, 127, 111};
	int b = bits[clamp(d, 0, 9)];
	float t = 0.17;
	float h = 0.0;
	bool top = p.y > 0.5;
	float inx = step(t, p.x) * step(p.x, 1.0 - t);
	if ((b & 1) != 0) h = max(h, inx * step(1.0 - t, p.y));
	if ((b & 64) != 0) h = max(h, inx * step(abs(p.y - 0.5), t * 0.5));
	if ((b & 8) != 0) h = max(h, inx * step(p.y, t));
	float left = step(p.x, t);
	float right = step(1.0 - t, p.x);
	if ((b & 2) != 0 && top) h = max(h, right);
	if ((b & 4) != 0 && !top) h = max(h, right);
	if ((b & 32) != 0 && top) h = max(h, left);
	if ((b & 16) != 0 && !top) h = max(h, left);
	return h;
}

// Decal colour and coverage at this point of the body (baked shading applied by the caller).
vec4 car_decal() {
	int kind = int(decal + 0.5);
	if (kind == 0) {
		return vec4(0.0);
	}
	vec3 p = v_local;
	vec3 n = normalize(v_lnormal);
	vec3 lo = body_lo.xyz;
	vec3 hi = body_hi.xyz;
	float height = max(hi.y - lo.y, 0.3);
	float len = max(hi.z - lo.z, 1.0);
	float side = step(0.55, abs(n.x));
	float top = step(0.4, n.y);
	vec3 c = decal_color.rgb;
	vec4 out_c = vec4(0.0);
	// Racing stripes: two bands over bonnet, roof and boot.
	if (kind == 1 || kind == 3) {
		float ax = abs(p.x);
		float s = step(0.06, ax) * step(ax, 0.2) * top;
		out_c = max(out_c, vec4(c, s));
	}
	// Number roundel on both doors, between the wheel arches.
	if (kind == 2 || kind == 3) {
		float u = p.x > 0.0 ? -p.z : p.z;
		vec2 q = vec2(u, p.y - (lo.y + height * 0.36));
		float r = min(0.24, height * 0.2);
		float disc = step(length(q), r) * side;
		if (disc > 0.0) {
			int num = int(clamp(decal_number, 0.0, 99.0) + 0.5);
			vec2 g = q / (r * 1.25);
			float lit = 0.0;
			if (num >= 10) {
				lit = max(fin_digit(vec2((g.x + 0.62) / 0.55, (g.y + 0.5)), num / 10),
					fin_digit(vec2((g.x - 0.07) / 0.55, (g.y + 0.5)), num % 10));
			} else {
				lit = fin_digit(vec2((g.x + 0.28) / 0.55, (g.y + 0.5)), num);
			}
			float lum = dot(c, vec3(0.3, 0.59, 0.11));
			vec3 ink = lum > 0.45 ? vec3(0.04) : vec3(0.95);
			out_c = vec4(mix(c, ink, lit), 1.0);
		}
	}
	// Side band along the whole flank at the waist.
	if (kind == 4) {
		float y0 = lo.y + height * 0.3;
		float b = step(y0, p.y) * step(p.y, y0 + height * 0.09) * side;
		float pin = step(y0 + height * 0.11, p.y) * step(p.y, y0 + height * 0.125) * side;
		out_c = vec4(c, max(b, pin));
	}
	// Flames licking back from the nose, over the bonnet and the front flanks.
	if (kind == 5) {
		float s = (p.z - lo.z) / len;
		float coord = side > 0.5 ? p.y * 9.0 : p.x * 7.0;
		float tongue = pow(abs(sin(coord * 1.7 + 0.6)), 0.6);
		float reach = 0.2 + 0.24 * tongue;
		float f = step(s, reach) * max(side, top);
		vec3 hot = mix(vec3(1.0, 0.86, 0.2), c, smoothstep(0.0, reach, s));
		float edge = step(reach - 0.03, s);
		out_c = vec4(mix(hot, vec3(0.06), edge), f);
	}
	// Chequered roof.
	if (kind == 6) {
		float roof = top * step(hi.y - height * 0.3, p.y);
		vec2 cell = floor(vec2(p.x, p.z) / 0.14);
		float chk = mod(cell.x + cell.y, 2.0);
		out_c = vec4(mix(vec3(0.05), c, chk), roof);
	}
	// Crate decals (D-072).
	float u_side = p.x > 0.0 ? -p.z : p.z;
	if (kind == 7) {
		// Pinstripes: a fine double line along the shoulder.
		float y0 = lo.y + height * 0.46;
		float l = (step(abs(p.y - y0), 0.008) + step(abs(p.y - y0 - 0.03), 0.006)) * side;
		out_c = vec4(c, min(l, 1.0));
	}
	if (kind == 8) {
		// Polka dots on flanks and top.
		vec2 q = side > 0.5 ? vec2(p.z, p.y) : vec2(p.x, p.z);
		vec2 cell = fract(q / 0.22) - 0.5;
		out_c = vec4(c, step(length(cell), 0.24) * max(side, top));
	}
	if (kind == 9) {
		// Camouflage: three blotchy tones.
		float nz = fin_noise(p * 3.2) * 0.65 + fin_noise(p * 7.0) * 0.35;
		vec3 dark = c * 0.45;
		vec3 tone = nz > 0.62 ? dark : (nz > 0.45 ? c : vec3(-1.0));
		out_c = tone.x < 0.0 ? vec4(0.0) : vec4(tone, 1.0);
	}
	if (kind == 10) {
		// Chequered flanks below the waist.
		float band = step(p.y, lo.y + height * 0.42) * side;
		vec2 cell = floor(vec2(p.z, p.y) / 0.11);
		out_c = vec4(mix(vec3(0.05), c, mod(cell.x + cell.y, 2.0)), band);
	}
	if (kind == 11) {
		// Lightning bolt along each side.
		float zig = abs(fract(u_side * 1.6) - 0.5) * 2.0;
		float yc = lo.y + height * (0.3 + 0.12 * zig);
		float w = 0.035 * (0.6 + 0.4 * smoothstep(-len * 0.5, len * 0.5, -u_side));
		out_c = vec4(c, step(abs(p.y - yc), w) * side);
	}
	if (kind == 12) {
		// Tiger stripes over the whole body.
		float wob = fin_noise(p * 2.5) * 1.6;
		float st = sin(p.z * 10.0 + wob * 2.0 + (side > 0.5 ? p.y * 4.0 : abs(p.x) * 5.0));
		out_c = vec4(c * 0.25 + vec3(0.02), step(0.55, st) * max(side, top));
	}
	if (kind == 13) {
		// Sunburst: rays fanning out from the rear wheel.
		vec2 q = vec2(u_side - (p.x > 0.0 ? -1.0 : 1.0) * len * 0.3, p.y - (lo.y + height * 0.25));
		float ang = atan(q.y, q.x);
		float ray = step(0.5, fract(ang * 9.0 / 3.1415927));
		float fade = step(length(q), len * 0.55);
		out_c = vec4(c, ray * fade * side);
	}
	if (kind == 14) {
		// Pixel blocks scattering towards the tail.
		float s = clamp((p.z - lo.z) / len, 0.0, 1.0);
		vec3 cell = floor(p / 0.09);
		float h = fin_hash(cell);
		float lit = step(h, s * s * 0.8) * max(side, top);
		out_c = vec4(mix(c, c * 0.55 + 0.4, step(0.5, fin_hash(cell + 7.0))), lit);
	}
	if (kind == 15) {
		// Galaxy: a deep space wrap with nebula and stars.
		float nb = fin_noise(p * 1.8) * 0.6 + fin_noise(p * 4.5) * 0.4;
		vec3 sky = mix(vec3(0.02, 0.01, 0.08), vec3(0.22, 0.04, 0.32), nb);
		sky = mix(sky, c, smoothstep(0.62, 0.85, nb) * 0.6);
		float star = step(0.992, fin_hash(floor(p * 70.0)));
		out_c = vec4(mix(sky, vec3(1.0), star), 1.0);
	}
	return out_c;
}

// Two digits (or one) of `num` in the box g in [-1,1]² (y up).
float fin_digits(vec2 g, int num) {
	if (num >= 10) {
		return max(fin_digit(vec2((g.x + 0.62) / 0.55, (g.y + 0.5)), num / 10),
			fin_digit(vec2((g.x - 0.07) / 0.55, (g.y + 0.5)), num % 10));
	}
	return fin_digit(vec2((g.x + 0.28) / 0.55, (g.y + 0.5)), num);
}

// The car's own number on both doors: a roundel, or big digits with a dark outline.
vec4 car_own_number() {
	int num = int(car_number.x + 0.5);
	if (car_number.x < 0.0) {
		return vec4(0.0);
	}
	vec3 p = v_local;
	vec3 n = normalize(v_lnormal);
	float side = step(0.55, abs(n.x));
	float height = max(body_hi.y - body_lo.y, 0.3);
	float u = p.x > 0.0 ? -p.z : p.z;
	vec3 c = car_number_color.rgb;
	if (car_number.y < 0.5) {
		vec2 q = vec2(u, p.y - (body_lo.y + height * 0.36));
		float r = min(0.24, height * 0.2);
		if (step(length(q), r) * side <= 0.0) {
			return vec4(0.0);
		}
		float lit = fin_digits(q / (r * 1.25), num);
		float lum = dot(c, vec3(0.3, 0.59, 0.11));
		vec3 ink = lum > 0.45 ? vec3(0.04) : vec3(0.95);
		float rim = step(r * 0.9, length(q));
		return vec4(mix(c, ink, max(lit, rim)), 1.0);
	}
	vec2 q = vec2(u, p.y - (body_lo.y + height * 0.38));
	float r = min(0.36, height * 0.3);
	vec2 g = q / r;
	float lit = fin_digits(g, num);
	float o = 0.07;
	float ring = max(max(fin_digits(g + vec2(o, 0.0), num), fin_digits(g - vec2(o, 0.0), num)),
		max(fin_digits(g + vec2(0.0, o), num), fin_digits(g - vec2(0.0, o), num)));
	return vec4(mix(vec3(0.05), c, lit), max(lit, ring) * side);
}

// Applies the decal over body paint `col` (paint = paint mask, shading = baked atlas shading).
vec3 car_apply_decal(vec3 col, float paint, vec3 shading) {
	vec4 d = car_decal();
	col = mix(col, clamp(d.rgb * shading, 0.0, 1.0), d.a * paint);
	vec4 own = car_own_number();
	return mix(col, clamp(own.rgb * shading, 0.0, 1.0), own.a * paint);
}

// Gloss multiplier of the finish (matte barely shines; chrome and metallic shine most).
// 0 gloss · 1 metallic · 2 pearl · 3 matte · 4 chrome · crate finishes 5 candy · 6 carbon fibre ·
// 7 holographic · 8 gold.
float finish_gloss() {
	int f = int(finish + 0.5);
	if (f == 3) return 0.08;
	if (f == 4) return 1.35;
	if (f == 1) return 1.15;
	if (f == 5) return 1.3;
	if (f == 7) return 1.2;
	if (f == 8) return 1.3;
	return 1.0;
}

// Base colour of the finish before decals: chrome and gold darken or tint the base (the
// reflection does the work), metallic and candy deepen it, carbon fibre replaces it with weave.
vec3 finish_albedo(vec3 col, float paint, vec3 shading) {
	int f = int(finish + 0.5);
	vec3 c = col;
	if (f == 4) {
		c = col * 0.25 + vec3(0.05);
	} else if (f == 1) {
		c = col * 0.88;
	} else if (f == 3) {
		c = col * 0.92 + vec3(0.015);
	} else if (f == 5) {
		c = clamp(col * col * 1.6 + col * 0.1, 0.0, 1.0);
	} else if (f == 6) {
		vec3 q = v_local * 55.0;
		float a = mod(floor(q.x + q.y) + floor(q.z), 2.0);
		float diag = fract((a > 0.5 ? q.z : q.x + q.y) * 1.0);
		c = vec3(0.04 + 0.05 * smoothstep(0.2, 0.8, diag)) * shading;
	} else if (f == 8) {
		c = vec3(0.6, 0.42, 0.1) * shading;
	}
	return mix(col, c, paint);
}

// The view-dependent part: pearl shifts hue at grazing angles, holographic runs through the rainbow.
vec3 finish_sheen(vec3 col, float paint, float fres) {
	int f = int(finish + 0.5);
	if (f == 2) {
		vec3 shift = clamp(col.gbr * 0.6 + col * 0.5 + vec3(0.08, 0.06, 0.12), 0.0, 1.0);
		col = mix(col, shift, paint * clamp(fres * 2.5, 0.0, 0.8));
	} else if (f == 7) {
		float h = fract(fres * 3.0 + v_local.z * 0.35 + v_local.y * 0.6);
		vec3 rb = clamp(abs(mod(h * 6.0 + vec3(0.0, 4.0, 2.0), 6.0) - 3.0) - 1.0, 0.0, 1.0);
		col = mix(col, rb * 0.85 + 0.1, paint * 0.55);
	}
	return col;
}

// Extra reflection strength on paint (chrome is a mirror, gold nearly).
float finish_reflect() {
	int f = int(finish + 0.5);
	return f == 4 ? 0.85 : (f == 8 ? 0.5 : 0.0);
}

// Metallic flakes: tiny sparkles that come and go as the view changes.
float finish_sparkle(vec3 view_dir) {
	int f = int(finish + 0.5);
	if (f != 1 && f != 8) {
		return 0.0;
	}
	vec3 cell = floor(v_local * 420.0);
	float h = fin_hash(cell + floor(view_dir * 9.0));
	return step(0.975, h) * 0.22;
}
