shader_type spatial;
// Small flat shapes with an ink edge (drops, birds). UV2.x: 1 fill, 0 outline.
render_mode unshaded, cull_disabled, shadows_disabled;
#include "common.gdshaderinc"
void fragment() { ALBEDO = UV2.x > 0.5 ? COLOR.rgb : INK; }
