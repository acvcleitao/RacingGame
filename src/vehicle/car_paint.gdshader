shader_type spatial;

// Car atlas shader. Texture alpha marks the material of each texel:
// 1.0 body paint (tinted by paint_color), ~0.63 trim/rims (tinted by trim_color),
// ~0.38 glass (glossy), 0 matte (rubber, plastic, lights). RGB holds baked shading/detail.

uniform sampler2D atlas : source_color, filter_nearest_mipmap;
instance uniform vec4 paint_color : source_color = vec4(0.9, 0.1, 0.25, 1.0);
instance uniform vec4 trim_color : source_color = vec4(0.85, 0.85, 0.88, 1.0);
// Paint finish: metallic flake amount and clear-coat gloss on body paint.
uniform float metallic : hint_range(0.0, 1.0) = 0.5;
uniform float clearcoat : hint_range(0.0, 1.0) = 1.0;
// Stylised environment reflection (sky above a sharp horizon, dark ground below), as era racing
// games faked shiny paint. Scale down for night tracks.
uniform float reflection : hint_range(0.0, 2.0) = 1.0;
uniform vec3 env_sky : source_color = vec3(0.6, 0.72, 0.95);
uniform vec3 env_horizon : source_color = vec3(1.0, 0.93, 0.85);
uniform vec3 env_ground : source_color = vec3(0.06, 0.06, 0.07);

// Linear value of the nominal body grey (sRGB 200) so nominal shading shows the exact paint colour.
const float NOMINAL = 0.578;

void fragment() {
	vec4 t = texture(atlas, UV);
	float paint = smoothstep(0.82, 0.95, t.a);
	float trim = smoothstep(0.5, 0.58, t.a) * (1.0 - paint);
	float glass = smoothstep(0.28, 0.34, t.a) * (1.0 - paint - trim);
	vec3 col = t.rgb;
	col = mix(col, clamp(t.rgb / NOMINAL * paint_color.rgb, 0.0, 1.0), paint);
	col = mix(col, clamp(t.rgb / NOMINAL * trim_color.rgb, 0.0, 1.0), trim);
	ALBEDO = col;

	vec3 n_w = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec3 v_w = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	vec3 r = reflect(-v_w, n_w);
	float above = smoothstep(-0.01, 0.04, r.y);
	vec3 env = mix(env_ground, mix(env_horizon, env_sky, clamp(r.y * 1.8, 0.0, 1.0)), above);
	float fres = pow(1.0 - clamp(dot(n_w, v_w), 0.0, 1.0), 4.0);
	float shine = paint * (0.06 + fres * 0.5) + glass * (0.15 + fres * 0.6) + trim * (0.2 + fres * 0.3);
	EMISSION = env * shine * reflection;
	ROUGHNESS = 0.9 - paint * 0.68 - trim * 0.7 - glass * 0.82;
	METALLIC = paint * metallic + trim * 0.85 + glass * 0.35;
	SPECULAR = 0.5 + glass * 0.3;
	CLEARCOAT = paint * clearcoat;
	CLEARCOAT_ROUGHNESS = 0.05;
}
