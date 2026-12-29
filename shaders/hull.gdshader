shader_type spatial;
render_mode unshaded, cull_back;
#include "common.gdshaderinc"
varying float y;
void vertex() { if (tree_bend > 0.0) VERTEX += lean(VERTEX) - VERTEX; y = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y; }
void fragment() { ALBEDO = mix(INK, MIST, sunk(y)); }
