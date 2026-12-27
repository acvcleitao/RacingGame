shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;

// Falling water: bright streaks racing down the sheet (UV.y grows downwards), foamier at the foot,
// softened at the side edges.
uniform vec4 water : source_color = vec4(0.72, 0.84, 0.88, 1.0);
uniform float speed = 1.6;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	vec2 uv = vec2(UV.x * 9.0, UV.y * 3.0 - TIME * speed);
	float streak = noise(vec2(uv.x * 2.0, uv.y * 0.6)) * 0.6 + noise(vec2(uv.x * 5.0, uv.y * 1.7)) * 0.4;
	float foam = smoothstep(0.75, 1.0, UV.y);
	vec3 c = mix(water.rgb, vec3(1.0), smoothstep(0.45, 0.85, streak) * 0.8 + foam * 0.6);
	float edge = smoothstep(0.0, 0.18, UV.x) * smoothstep(1.0, 0.82, UV.x);
	ALBEDO = c;
	ALPHA = clamp((0.55 + streak * 0.4 + foam * 0.3) * edge, 0.0, 0.95);
}
