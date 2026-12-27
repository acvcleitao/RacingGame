shader_type spatial;
render_mode cull_disabled;

// Track surfaces (road, terrain, walls, rock, buildings): a crisp texture projected from the world
// on three axes (as the standard triplanar material does), multiplied by vertex colours and a tint,
// with the PS1 vertex wobble (D-051): vertices snap to a coarse screen grid when ps1_snap > 0.

global uniform float ps1_snap;
uniform sampler2D albedo_tex : source_color, filter_nearest_mipmap, repeat_enable, hint_default_white;
uniform vec4 tint : source_color = vec4(1.0);
uniform float uv_scale = 0.125;
uniform bool use_vcol = true;
uniform float rough = 0.95;
uniform float spec = 0.25;

varying vec3 tri_pos;
varying vec3 tri_w;

void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	tri_pos = wp * uv_scale * vec3(1.0, -1.0, 1.0);
	tri_w = abs(wn);
	tri_w /= dot(tri_w, vec3(1.0));
	// Always written: once a shader sets POSITION, a vertex left without one is lost.
	vec4 clip = PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0));
	if (ps1_snap > 0.0 && clip.w > 0.2 && clip.w < 250.0 && all(lessThan(abs(clip.xy), vec2(clip.w * 1.5)))) {
		vec2 grid = vec2(ps1_snap * VIEWPORT_SIZE.x / VIEWPORT_SIZE.y, ps1_snap);
		clip.xy = round(clip.xy / clip.w * grid) / grid * clip.w;
	}
	POSITION = clip;
}

vec3 to_linear(vec3 c) {
	return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(0.04045, c));
}

void fragment() {
	vec4 s = texture(albedo_tex, tri_pos.xy) * tri_w.z
		+ texture(albedo_tex, tri_pos.xz) * tri_w.y
		+ texture(albedo_tex, tri_pos.zy * vec2(-1.0, 1.0)) * tri_w.x;
	vec3 c = s.rgb * tint.rgb;
	if (use_vcol) {
		c *= to_linear(COLOR.rgb);
	}
	ALBEDO = c;
	ROUGHNESS = rough;
	SPECULAR = spec;
}
