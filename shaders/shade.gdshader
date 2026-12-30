shader_type spatial;
// The shadow under something in the air.
render_mode unshaded, shadows_disabled, depth_draw_never;
#include "common.gdshaderinc"
void fragment() { vec2 p = (UV - 0.5) * 2.0; float r = length(p) + (vnoise(p * 4.0) - 0.5) * 0.2; if (r > 0.92) discard; ALBEDO = INK * 0.6; ALPHA = 0.42; }
