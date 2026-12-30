shader_type spatial;
// A drawn explosion, one sheet turned to the camera: a white star, then fire, then smoke that is eaten from the inside.
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, depth_test_disabled;
#include "common.gdshaderinc"
uniform float age = 0.0; uniform float seed = 0.0;
void fragment() {
	float t = floor(age * 14.0) / 14.0; vec2 p = (UV - 0.5) * 2.0; float l = length(p); vec2 dir = p / max(l, 0.001);
	float grow = 1.0 - pow(1.0 - min(t * 2.8 + 0.18, 1.0), 3.0); float star = abs(fract(atan(p.y, p.x) / 6.2832 * 11.0 + seed) - 0.5) * 2.0;
	float puff = vnoise(dir * 2.3 + seed) * 0.30 + vnoise(dir * 5.2 + seed + t * 1.6) * 0.16;
	float edge = grow * (0.52 + puff) + star * star * 0.34 * smoothstep(0.34, 0.0, t) * (0.6 + 0.8 * vnoise(dir * 4.0 + seed)); float d = edge - l;
	float bite = vnoise(p * 3.0 + seed + vec2(0.0, t * 1.3)) * 0.65 + vnoise(p * 7.5 + seed) * 0.35; float gone = smoothstep(0.34, 1.0, t) * 1.05;
	float rim = min(d, (bite - gone) * 0.55 + step(t, 0.33)); if (rim < 0.0) discard;
	float hot = d / max(edge, 0.01) + (vnoise(p * 4.5 + seed + t) - 0.5) * 0.35 - t * 0.95;
	vec3 smoke = mix(vec3(0.150, 0.112, 0.112), vec3(0.255, 0.180, 0.170), step(0.5, vnoise(p * 3.4 + seed + 5.0) + p.y * -0.25));
	vec3 c = mix(smoke, vec3(0.62, 0.17, 0.08), step(-0.34, hot)); c = mix(c, vec3(0.98, 0.42, 0.12), step(-0.16, hot)); c = mix(c, vec3(1.10, 0.76, 0.30), step(0.06, hot)); c = mix(c, vec3(1.25, 1.12, 0.84), step(0.30, hot));
	if (t < 0.10) c = mix(vec3(1.25, 1.12, 0.84), vec3(1.0, 0.55, 0.18), step(d, 0.13));
	ALBEDO = mix(c, INK, step(rim, 0.042)); ALPHA = 1.0;
}
