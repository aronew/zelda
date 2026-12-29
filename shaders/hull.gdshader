shader_type spatial;
render_mode unshaded, cull_back;
#include "common.gdshaderinc"
void fragment() { ALBEDO = INK; }
