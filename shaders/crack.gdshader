shader_type spatial;
// The ground has split: black edges, and deep down a red light that comes and goes. Lies flat on the stone.
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, blend_mix;
#include "common.gdshaderinc"
uniform float seed = 1.0;
float bough(vec2 p, vec2 a, vec2 b, float w0, float w1, float s) {              // how far inside one branch: over nought is inside
	vec2 d = b - a; float l = length(d); d /= l; vec2 q = p - a; float u = clamp(dot(q, d) / l, 0.0, 1.0); float bend = (vnoise(vec2(u * 5.0 + s, s * 1.7)) - 0.5) * 0.26 * l * u * (1.35 - u) + (vnoise(vec2(u * 17.0, s * 3.1)) - 0.5) * 0.05;
	return mix(w0, w1, u) * (0.72 + 0.56 * vnoise(vec2(u * 11.0 + s * 2.0, s))) - length(vec2(dot(q, vec2(-d.y, d.x)) - bend, max(0.0, abs(dot(q, d) - l * 0.5) - l * 0.5)));
}
void fragment() {
	vec2 p = (UV - 0.5) * vec2(2.2, 1.3) * 1.0; float s = seed;
	float d = max(bough(p, vec2(-0.02, 0.0), vec2(-0.98, 0.10), 0.085, 0.004, s), bough(p, vec2(-0.02, 0.0), vec2(0.96, -0.08), 0.085, 0.004, s + 3.0));
	d = max(d, bough(p, vec2(-0.30, 0.03), vec2(-0.62, 0.46), 0.045, 0.003, s + 5.0)); d = max(d, bough(p, vec2(0.28, 0.0), vec2(0.60, -0.50), 0.050, 0.003, s + 7.0));
	d = max(d, bough(p, vec2(0.10, 0.02), vec2(0.34, 0.50), 0.040, 0.003, s + 9.0)); d = max(d, bough(p, vec2(-0.18, 0.0), vec2(-0.36, -0.46), 0.040, 0.003, s + 11.0));
	float t = air_t; float beat = 0.84 + 0.16 * sin(t * 1.7 + s) + 0.10 * vnoise(vec2(t * 2.3, s)); float hot = smoothstep(0.0, 0.075, d + 0.02 * vnoise(p * 9.0 + vec2(0.0, t * 0.5)));
	vec3 c = mix(vec3(0.030, 0.020, 0.022), mix(vec3(0.62, 0.075, 0.035), vec3(1.0, 0.52, 0.20), smoothstep(0.35, 1.0, hot)), smoothstep(0.012, 0.030, d) * beat);
	float edge = smoothstep(-0.026, -0.018, d); float glow = (1.0 - smoothstep(0.0, 0.42, -d)) * 0.34 * beat * smoothstep(1.10, 0.70, length(p * vec2(1.0, 1.7)));
	ALBEDO = mix(vec3(0.72, 0.13, 0.06), c, edge); ALPHA = max(edge, glow * (1.0 - edge));
}
