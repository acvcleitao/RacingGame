shader_type spatial;
render_mode cull_disabled, fog_disabled, ambient_light_disabled, specular_disabled, diffuse_lambert, blend_mix, depth_draw_opaque;

#define PSX_HD
#define PSX_BLEND
#include "res://src/visual/psx_standard.gdshaderinc"
