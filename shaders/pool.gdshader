shader_type spatial;
// The cold light a small creature throws on the stone around its feet.
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never;
uniform float might = 1.0;
#include "common.gdshaderinc"
// drawn, not measured: two washes with a wandering edge
void fragment() {
	vec2 p = (UV - 0.5) * 2.0; float r = length(p) + (vnoise(p * 3.1 + floor(air_t * 5.0) * 0.31) - 0.5) * 0.22 + (vnoise(p * 9.0) - 0.5) * 0.06;
	float a = 0.10 * smoothstep(0.60, 0.56, r) + 0.13 * (1.0 - smoothstep(0.26, 0.98, r)); if (a < 0.004) discard;
	ALBEDO = vec3(0.20, 0.52, 0.66) * a * might; ALPHA = 1.0;
}
