shader_type spatial;
// One long splash that follows the blade: tongues with an ink edge and three flat tones, never glowing.
// Idea from Twins' blood.gdshader, redrawn with outlines for this game.
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
#include "common.gdshaderinc"
uniform float life = 0.4;
uniform float seed = 0.0;
float h1(float x) { return fract(sin(x * 127.1 + 3.7) * 43758.5453); }
void fragment() {
	float t = floor(life * 7.0 + 0.5) / 7.0;                 // a handful of held drawings
	vec2 q = vec2(UV.x, UV.y - 0.5); float open = 1.0 - pow(1.0 - t, 4.0); float s = seed * 7.3;
	float bend = (h1(s + 2.0) - 0.5) * 1.1; float best = 1.0; float side = 0.0; float along = 0.0;
	for (int i = 0; i < 7; i++) {
		float h = h1(float(i) + s), g = h1(float(i) * 3.1 + s + 9.0), j = h1(float(i) * 5.7 + s + 2.0);
		float an = (h - 0.5) * 0.95; vec2 e = vec2(cos(an), sin(an)); float len = 0.32 + 0.56 * g * g;
		float s1 = len * open, s0 = len * smoothstep(0.10, 1.0, t) * 0.96;
		float u = dot(q, e), v = q.y * e.x - q.x * e.y - bend * (0.5 + j) * u * u * 0.55 + sin(u * 26.0 + h * 40.0) * 0.007;
		float f = (u - s0) / max(s1 - s0, 0.001);
		float wd = (0.008 + 0.034 * j) * (0.25 + 0.75 * clamp(f, 0.0, 1.0) + 0.25 * sin(f * 13.0 + h * 30.0) * f) * (f > 0.8 ? sqrt(max(1.0 - pow((f - 0.8) / 0.2, 2.0), 0.0)) : 1.0);
		float d = max(abs(v) - wd, max(-f, f - 1.0) * max(s1 - s0, 0.02));
		if (d < best) { best = d; side = v / max(wd, 0.001); along = f; }
		for (int b = 0; b < 2; b++) {                         // beads that broke off and fly ahead
			float o = s1 + (0.05 + 0.07 * float(b)) * open * (0.6 + j);
			vec2 z = vec2((u - o) * 0.7, q.y * e.x - q.x * e.y - bend * (0.5 + j) * o * o * 0.55);
			float rr = (0.019 - 0.006 * float(b)) * (0.5 + j) * (1.0 - smoothstep(0.6, 1.0, t)); float k = length(z) - rr;
			if (rr > 0.002 && k < best) { best = k; side = z.y / rr; along = 1.0; }
		}
	}
	if (best > 0.0085) discard;
	vec3 c = side < -0.15 && along > 0.35 ? vec3(0.80, 0.19, 0.17) : (side > 0.45 ? vec3(0.36, 0.07, 0.08) : vec3(0.60, 0.11, 0.115));
	ALBEDO = best > 0.0 ? INK : c;
}
