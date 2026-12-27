shader_type spatial;
render_mode cull_disabled, vertex_lighting;

// Track surfaces (road, terrain, walls, rock, buildings): a crisp texture projected from the world
// on three axes (as the standard triplanar material does), multiplied by vertex colours and a tint,
// with the PS1 vertex wobble (D-051): vertices snap to a coarse screen grid when ps1_snap > 0.
// D-055: lit per vertex (Gouraud, as the console did) and, with ps1_affine > 0, the texture is
// partly interpolated without perspective correction, so it swims slightly on big polygons.

global uniform float ps1_snap;
global uniform float ps1_affine;
uniform sampler2D albedo_tex : source_color, filter_nearest_mipmap, repeat_enable, hint_default_white;
uniform vec4 tint : source_color = vec4(1.0);
uniform float uv_scale = 0.125;
uniform bool use_vcol = true;
uniform float rough = 0.95;
uniform float spec = 0.25;
// M16 (D-056): textures laid along the track (road, kerbs, lines) use the mesh UVs instead of the
// world projection: u across, v along, in tiles.
uniform bool use_uv = false;
// M16 iteration 2 (D-057): per-material colour restraint (grass less saturated, kerbs untouched).
uniform float saturation = 1.0;

varying vec3 tri_pos;
varying vec3 tri_w;
varying vec4 tri_aff;

void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	tri_pos = use_uv ? vec3(UV, 0.0) : wp * uv_scale * vec3(1.0, -1.0, 1.0);
	tri_w = abs(wn);
	tri_w /= dot(tri_w, vec3(1.0));
	// Always written: once a shader sets POSITION, a vertex left without one is lost.
	vec4 clip = PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0));
	if (ps1_snap > 0.0 && clip.w > 0.2 && clip.w < 250.0 && all(lessThan(abs(clip.xy), vec2(clip.w * 1.5)))) {
		vec2 grid = vec2(ps1_snap * VIEWPORT_SIZE.x / VIEWPORT_SIZE.y, ps1_snap);
		clip.xy = round(clip.xy / clip.w * grid) / grid * clip.w;
	}
	POSITION = clip;
	float aw = max(clip.w, 1.0);
	tri_aff = vec4(tri_pos * aw, aw);
}

vec3 to_linear(vec3 c) {
	return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(0.04045, c));
}

void fragment() {
	vec3 tp = mix(tri_pos, tri_aff.xyz / tri_aff.w, ps1_affine);
	vec4 s;
	if (use_uv) {
		s = texture(albedo_tex, tp.xy);
	} else {
		s = texture(albedo_tex, tp.xy) * tri_w.z
			+ texture(albedo_tex, tp.xz) * tri_w.y
			+ texture(albedo_tex, tp.zy * vec2(-1.0, 1.0)) * tri_w.x;
	}
	vec3 c = s.rgb * tint.rgb;
	if (use_vcol) {
		c *= to_linear(COLOR.rgb);
	}
	ALBEDO = mix(vec3(dot(c, vec3(0.2126, 0.7152, 0.0722))), c, saturation);
	ROUGHNESS = rough;
	SPECULAR = spec;
}
