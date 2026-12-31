shader_type spatial;
// A fire with several tongues, painted in four flat colours. Stands up straight before the camera.
render_mode unshaded, cull_disabled, shadows_disabled;
#include "common.gdshaderinc"
uniform float seed = 0.0;
varying flat float gale; varying vec4 fog;
void vertex() {
	gale = gust_at(MODEL_MATRIX[3].xz); fog = smoke(MODEL_MATRIX[3].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}
float tongue(vec2 p, float x, float h, float w, float t, float k) {      // above nought: inside
	float y = p.y / h; float sway = (vnoise(vec2(p.y * 2.4 - t * 1.7, k)) - 0.5) * 0.85 * y + (vnoise(vec2(p.y * 6.0 - t * 3.6, k + 5.0)) - 0.5) * 0.22 * y;
	return w * pow(max(1.0 - y, 0.0), 0.70) * smoothstep(-0.10, 0.20, p.y) - abs(p.x - x * (1.0 - 0.45 * y) - sway) - max(y - 1.0, 0.0);
}
float fire(vec2 p, float t, float s) {
	float a = tongue(p, 0.0, 0.98 * s, 0.40 * s, t, 1.0 + seed); a = max(a, tongue(p, -0.27, (0.56 + 0.12 * sin(t * 2.3 + seed)) * s, 0.27 * s, t + 3.0, 4.0 + seed)); a = max(a, tongue(p, 0.29, (0.62 + 0.12 * sin(t * 1.9 + 2.0 + seed)) * s, 0.25 * s, t + 7.0, 8.0 + seed));
	return a + (vnoise(vec2(p.x * 7.0, p.y * 5.0 - t * 4.0)) - 0.5) * 0.10 * smoothstep(0.1, 0.5, p.y);
}
void fragment() {
	float t = floor(air_t * 14.0) / 14.0 + seed; vec2 p = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y); p.x -= gale * p.y * 0.6; p.y -= 0.05;
	float a = fire(p, t, 1.0); vec2 sp = vec2(p.x * 5.0, p.y * 5.0 - t * 1.6); float bit = step(length(fract(sp) - 0.5 - 0.25 * (vec2(vhash(floor(sp)), vhash(floor(sp) + 3.0)) - 0.5)), 0.10) * step(0.80, vhash(floor(sp) + 9.0)) * step(abs(p.x), 0.42) * step(0.45, p.y);
	if (a < 0.0 && bit < 0.5) discard;
	vec3 c = vec3(0.80, 0.30, 0.12); float b = fire(p * vec2(1.06, 1.12), t, 0.92), d = fire(p * vec2(1.10, 1.30), t, 0.80), e = fire(p * vec2(1.25, 1.75), t, 0.70);
	c = mix(c, vec3(0.93, 0.45, 0.15), step(0.015, b)); c = mix(c, vec3(1.0, 0.68, 0.24), step(0.045, d)); c = mix(c, vec3(1.05, 0.88, 0.46), step(0.075, e)); if (bit > 0.5 && a < 0.0) c = vec3(1.0, 0.62, 0.22);
	ALBEDO = mix(c, fog.rgb, fog.a * 0.7);
}
