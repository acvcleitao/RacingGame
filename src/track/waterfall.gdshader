shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;

// Falling water: long white streaks racing down a translucent blue-grey strand (UV.y grows
// downwards), broken into threads by gaps, ragged at the edges, foamier at the foot. With `pool` on,
// a churning ring of foam on the water where the fall lands.
uniform vec4 water : source_color = vec4(0.62, 0.74, 0.78, 1.0);
uniform float speed = 1.9;
uniform float seed = 0.0;
uniform bool pool = false;
varying vec2 local;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	local = VERTEX.xz;
}

void fragment() {
	if (pool) {
		float r = length(local) / 5.5;
		float ang = atan(local.y, local.x);
		float churn = noise(vec2(ang * 4.0 + seed, r * 6.0 - TIME * 1.3)) * 0.6 + noise(vec2(ang * 9.0, r * 14.0 - TIME * 2.1)) * 0.4;
		float a = smoothstep(1.0, 0.35, r) * smoothstep(0.3, 0.7, churn);
		ALBEDO = vec3(0.93, 0.96, 0.97);
		ALPHA = clamp(a * 0.85, 0.0, 0.85);
	} else {
		float t = TIME * speed;
		float wob = (noise(vec2(UV.y * 6.0 - t * 0.5, seed)) - 0.5) * 0.22;
		float x = UV.x + wob;
		vec2 uv = vec2(x * 5.0 + seed, UV.y * 2.2 - t);
		float s1 = noise(vec2(uv.x * 3.0, uv.y * 0.3));
		float s2 = noise(vec2(uv.x * 8.0 + 3.1, uv.y * 0.8 - t * 0.3));
		float streak = s1 * 0.6 + s2 * 0.4;
		float threads = smoothstep(0.2, 0.55, noise(vec2(uv.x * 1.6 + 7.0, uv.y * 0.25)));
		float foam = smoothstep(0.72, 1.0, UV.y);
		vec3 c = mix(water.rgb * 0.8, vec3(0.95, 0.97, 0.98), smoothstep(0.3, 0.75, streak) * 0.9 + foam * 0.5);
		float edge = smoothstep(0.0, 0.3, x) * smoothstep(1.0, 0.7, x);
		float a = (0.3 + streak * 0.6) * mix(0.45, 1.0, threads) + foam * 0.35;
		ALBEDO = c;
		ALPHA = clamp(a * edge, 0.0, 0.92);
	}
}
