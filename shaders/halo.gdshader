shader_type spatial;
// The light a fire throws into the smoky air around it.
render_mode unshaded, cull_disabled, shadows_disabled, blend_add, depth_draw_never;
#include "common.gdshaderinc"
uniform vec4 tint : source_color = vec4(0.62, 0.22, 0.06, 1.0);
void vertex() { MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]); }
void fragment() { float d = length(UV * 2.0 - 1.0); float f = 1.0 + 0.07 * sin(TIME * 7.0 + NODE_POSITION_WORLD.x) + 0.05 * sin(TIME * 17.0); ALBEDO = tint.rgb * pow(max(1.0 - d, 0.0), 1.9) * f; }
