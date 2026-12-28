shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, blend_mix, depth_draw_opaque;

// Semi-transparent variant (catch fence and similar): PS1 "average" blending is close to this.
#define PSX_BLEND
#include "res://src/visual/psx_standard.gdshaderinc"
