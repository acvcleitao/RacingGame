shader_type spatial;

// Car atlas shader. Texture alpha marks the material of each texel:
// 1.0 body paint (tinted by paint_color), ~0.63 trim/rims (tinted by trim_color),
// ~0.38 glass (glossy), low = matte (rubber, plastic, lights). RGB holds baked shading/detail.
// The look aims at late-90s console racers: smooth-shaded solid paint, a soft blurry
// environment reflection (bright sky on upper panels, darker ground on lower ones) and a
// sun highlight, rather than a modern mirror-like metallic finish.

uniform sampler2D atlas : source_color, filter_nearest_mipmap;
instance uniform vec4 paint_color : source_color = vec4(0.62, 0.04, 0.07, 1.0);
instance uniform vec4 trim_color : source_color = vec4(0.85, 0.85, 0.88, 1.0);

// Paint finish.
uniform float gloss : hint_range(0.0, 1.0) = 0.6;
// Soft environment reflection strength (scale down for night tracks).
uniform float reflection : hint_range(0.0, 2.0) = 1.0;
uniform vec3 env_sky : source_color = vec3(0.55, 0.66, 0.82);
uniform vec3 env_horizon : source_color = vec3(0.86, 0.8, 0.74);
uniform vec3 env_ground : source_color = vec3(0.1, 0.1, 0.1);

// Linear value of the nominal body grey (sRGB 200) so nominal shading shows the exact paint colour.
const float NOMINAL = 0.578;

vec3 environment(vec3 r) {
	// Wide, soft bands: no hard horizon line (era environment maps were small and blurry).
	vec3 upper = mix(env_horizon, env_sky, smoothstep(0.05, 0.7, r.y));
	return mix(env_ground, upper, smoothstep(-0.35, 0.2, r.y));
}

void fragment() {
	vec4 t = texture(atlas, UV);
	float paint = smoothstep(0.82, 0.95, t.a);
	float trim = smoothstep(0.5, 0.58, t.a) * (1.0 - paint);
	float glass = smoothstep(0.28, 0.34, t.a) * (1.0 - paint - trim);
	vec3 col = t.rgb;
	col = mix(col, clamp(t.rgb / NOMINAL * paint_color.rgb, 0.0, 1.0), paint);
	col = mix(col, clamp(t.rgb / NOMINAL * trim_color.rgb, 0.0, 1.0), trim);
	ALBEDO = col;
	ROUGHNESS = mix(0.9, mix(0.7, 0.3, gloss), paint) - trim * 0.55 - glass * 0.75;
	METALLIC = trim * 0.8;
	SPECULAR = 0.5 + paint * 0.2 * gloss + glass * 0.3;

	vec3 n_w = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec3 v_w = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	vec3 r = reflect(-v_w, n_w);
	vec3 env = environment(r);
	float fres = pow(1.0 - clamp(dot(n_w, v_w), 0.0, 1.0), 3.0);
	// Paint reflections pick up some of the paint colour, like the tinted reflections of real lacquer.
	vec3 paint_env = env * mix(vec3(1.0), paint_color.rgb * 2.0, 0.3);
	vec3 shine = paint_env * paint * (0.05 + fres * 0.3) * gloss
		+ env * glass * (0.12 + fres * 0.5)
		+ env * trim * (0.15 + fres * 0.25);
	EMISSION = shine * reflection;
}
