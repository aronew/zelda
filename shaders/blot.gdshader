shader_type spatial;
// A spot of ink on the stone under something small and pale. White on black is read before anything else on the page. COLOR.r is its seed.
render_mode unshaded, blend_mix, cull_disabled, shadows_disabled, depth_draw_never;
#include "common.gdshaderinc"
void fragment() {
	vec2 p = (UV - 0.5) * 2.0; float a = atan(p.y, p.x); float k = COLOR.r * 40.0;
	float rim = 0.74 + 0.10 * sin(a * 2.0 + k) + 0.07 * sin(a * 5.0 - k * 1.7) + 0.05 * sin(a * 9.0 + k * 0.6);
	ALPHA = COLOR.a * (1.0 - smoothstep(rim - 0.05, rim, length(p))); ALBEDO = INK;
}
