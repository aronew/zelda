shader_type spatial;
// The mark of a blow: a jagged star with an ink edge, longest the way the blow travels, that hollows out as it fades.
render_mode unshaded, cull_disabled, shadows_disabled, depth_test_disabled, depth_draw_never;
#include "common.gdshaderinc"
uniform float life = 0.0; uniform float seed = 0.0; uniform vec3 tint = vec3(1.0); uniform float points = 11.0;
void fragment() {
	vec2 p = (UV - 0.5) * 2.0; float r = length(p); float a = atan(p.y, p.x) / TAU + 0.5;
	float k = floor(a * points); float f = abs(fract(a * points) - 0.5) * 2.0;
	float len = min(0.96, (0.30 + 0.42 * vhash(vec2(k, seed))) * mix(0.70, 1.75, pow(abs(cos(a * TAU)), 4.0)));
	float grow = smoothstep(0.0, 0.22, life); float star = grow / mix(1.0 / len, 1.0 / 0.17, f);          // straight edges between the points
	float hole = star * smoothstep(0.35, 1.0, life);
	if (r > star || r < hole * 0.96) discard;
	ALBEDO = star - r < 0.045 ? INK : mix(tint, vec3(1.08, 1.05, 0.98), step(r, star * 0.62));
}
