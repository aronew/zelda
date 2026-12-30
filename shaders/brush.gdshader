shader_type spatial;
// The one great cut: a loaded brush dragged across the picture. Black with a burning heart, dry at the end, gone in half a second.
render_mode unshaded, cull_disabled, shadows_disabled, depth_test_disabled, depth_draw_never;
#include "common.gdshaderinc"
uniform float life = 0.0; uniform float seed = 0.0;
void fragment() {
	float u = UV.x; float bow = 0.20 * sin(PI * u) * (fract(seed * 3.7) > 0.5 ? 1.0 : -1.0); float side = UV.y - 0.5 - bow * 0.5, v = abs(side) * 2.0;
	float head = clamp(life * 7.0, 0.0, 1.0) * 1.02; if (u > head) discard;
	float body = pow(clamp(u / 0.34, 0.0, 1.0), 0.75) * (1.0 - 0.72 * pow(clamp((u - 0.34) / 0.66, 0.0, 1.0), 1.4)) * 0.74 * smoothstep(0.0, 0.16, head - u + 0.02); float rough = (vnoise(vec2(u * 7.0 + seed, side * 5.0)) - 0.5) * 0.42 + (vnoise(vec2(u * 26.0 + seed, side * 18.0)) - 0.5) * 0.16;
	float thin = 1.0 - smoothstep(0.25, 1.0, life); float e = body * thin + rough * body - v; if (e < 0.0) discard;
	float lane = vnoise(vec2(u * 2.0 + seed, UV.y * 26.0)); if (lane > 1.18 - 0.60 * smoothstep(0.35, 1.0, u) - 0.75 * life) discard;       // bristles running out of ink
	float hot = body * thin * 0.36 + rough * 0.45 * body - v - 0.30 * step(0.70, vnoise(vec2(u * 3.0 + seed, UV.y * 40.0))) * smoothstep(0.2, 0.9, u); vec3 gold = mix(vec3(1.10, 0.52, 0.12), vec3(1.30, 1.16, 0.80), smoothstep(0.0, 0.16, hot));
	ALBEDO = hot > 0.0 && life < 0.62 ? gold : INK; ALPHA = 1.0 - smoothstep(0.70, 1.0, life);
}
