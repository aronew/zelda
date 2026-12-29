shader_type spatial;
render_mode unshaded, cull_disabled;
#include "common.gdshaderinc"
void fragment() { ALBEDO = INK; }
