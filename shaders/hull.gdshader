shader_type spatial;
render_mode unshaded, cull_back;
#include "common.gdshaderinc"
void vertex() { if (tree_bend > 0.0) VERTEX += lean(VERTEX) - VERTEX; }
void fragment() { ALBEDO = INK; }
