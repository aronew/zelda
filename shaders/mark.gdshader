shader_type spatial;
// Where a blow will land: a brushed red ring, filling from the middle as time runs out.
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
#include "common.gdshaderinc"
uniform float life = 0.0;
void fragment() {
	vec2 p = (UV - 0.5) * 2.0; float r = length(p) + (vnoise(p * 5.0 + 3.0) - 0.5) * 0.05; float an = atan(p.y, p.x);
	float rim = smoothstep(0.055, 0.03, abs(r - 0.92)) * step(0.16, vnoise(vec2(an * 5.0, 2.0)));
	float edge = smoothstep(0.03, 0.015, abs(r - 0.92 * life)); float fill = step(r, 0.92 * life);
	float hatch = step(0.62, fract((p.x + p.y * 0.8) * 7.0 + vnoise(p * 6.0) * 0.4)) * step(r, 0.92);
	float a = max(max(rim, edge * 0.9), max(fill * 0.30, hatch * 0.20));
	if (a < 0.02) discard;
	ALBEDO = mix(vec3(0.62, 0.13, 0.10), vec3(1.05, 0.36, 0.24), max(rim, edge)); ALPHA = a * smoothstep(0.0, 0.12, life);
}
