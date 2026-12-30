shader_type spatial;
// Burnt ground: a ragged star with drawn strokes running out of it.
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
#include "common.gdshaderinc"
uniform float seed = 0.0; uniform float left = 1.0;
void fragment() {
	vec2 p = (UV - 0.5) * 2.0; float l = length(p); vec2 dir = p / max(l, 0.001);
	float r = 0.40 + vnoise(dir * 2.6 + seed) * 0.34 + vnoise(dir * 9.0 + seed) * 0.16; float d = r - l + (vnoise(p * 9.0 + seed) - 0.5) * 0.16;
	float ray = step(0.74, vnoise(vec2(atan(p.y, p.x) * 7.0, seed))) * step(l, 0.96 - 0.3 * vnoise(dir * 6.0 + seed)) * step(0.35, vnoise(p * 6.0));
	float a = 0.50 * step(0.0, d) + 0.30 * step(0.17, d); ALBEDO = vec3(0.062, 0.050, 0.048); ALPHA = max(a, ray * 0.55 * step(0.2, l)) * left;
}
