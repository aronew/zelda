shader_type spatial;
// A shot, drawn as one dab of the brush: white heart, coloured rim, ink edge, a tail that frays. INSTANCE_CUSTOM: seed, kind (0 its, 1 yours), age.
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
#include "common.gdshaderinc"
varying flat vec4 q;
void vertex() { q = INSTANCE_CUSTOM; }
void fragment() {
	vec2 p = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y * 2.0); float hx = 0.44; float beat = 1.0 + 0.10 * sin(q.z * 26.0 + q.x * 40.0);
	float back = clamp((hx - p.x) / (hx + 1.0), 0.0, 1.0); float lick = (vnoise(vec2(p.x * 3.0 + q.z * 9.0, q.x * 50.0)) - 0.5) * 0.34 * back;
	float half_w = p.x > hx ? sqrt(max(0.0, 0.25 - (p.x - hx) * (p.x - hx))) : 0.5 * pow(1.0 - back, 0.85);
	float edge = half_w * beat - abs(p.y + lick);          // how far inside the dab
	if (edge < 0.0) discard;
	float heart = 0.30 - length((p - vec2(hx, 0.0)) * vec2(0.8, 1.0));
	vec3 rim = q.y > 0.5 ? vec3(1.10, 0.56, 0.14) : vec3(0.36, 0.86, 1.10); vec3 core = q.y > 0.5 ? vec3(1.25, 1.06, 0.66) : vec3(1.20, 1.30, 1.30);
	ALBEDO = edge < 0.10 ? INK : heart > 0.0 ? core : rim;
}
