shader_type spatial;
// The blue flames in the urns, all of them in one stroke. INSTANCE_CUSTOM: size, seed.
render_mode unshaded, cull_disabled, shadows_disabled;
#include "common.gdshaderinc"
varying flat float gale; varying vec4 fog; varying flat float seed;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz; gale = gust_at(o.xz); fog = smoke(o); seed = INSTANCE_CUSTOM.y;
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * INSTANCE_CUSTOM.x, INV_VIEW_MATRIX[1] * INSTANCE_CUSTOM.x, INV_VIEW_MATRIX[2], vec4(o, 1.0));
}
float tongue(vec2 p, float x, float h, float w, float t, float k) {      // above nought: inside
	float y = p.y / h; float sway = (vnoise(vec2(p.y * 2.4 - t * 1.7, k)) - 0.5) * 0.85 * y + (vnoise(vec2(p.y * 6.0 - t * 3.6, k + 5.0)) - 0.5) * 0.26 * y;
	return w * pow(max(1.0 - y, 0.0), 0.78) * smoothstep(-0.10, 0.20, p.y) - abs(p.x - x * (1.0 - 0.45 * y) - sway) - max(y - 1.0, 0.0);
}
float fire(vec2 p, float t, float s) {
	float a = tongue(p, 0.0, 1.0 * s, 0.33 * s, t, 1.0 + seed); a = max(a, tongue(p, -0.20, (0.50 + 0.14 * sin(t * 2.3 + seed)) * s, 0.20 * s, t + 3.0, 4.0 + seed)); a = max(a, tongue(p, 0.21, (0.60 + 0.14 * sin(t * 1.9 + 2.0 + seed)) * s, 0.19 * s, t + 7.0, 8.0 + seed));
	return a + (vnoise(vec2(p.x * 7.0, p.y * 5.0 - t * 4.0)) - 0.5) * 0.09 * smoothstep(0.1, 0.5, p.y);
}
void fragment() {
	float t = floor(air_t * 14.0) / 14.0 + seed; vec2 p = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y); p.x -= gale * p.y * 0.6; p.y -= 0.05;
	float a = fire(p, t, 1.0); vec2 sp = vec2(p.x * 5.0, p.y * 5.0 - t * 1.6); float bit = step(length(fract(sp) - 0.5 - 0.25 * (vec2(vhash(floor(sp)), vhash(floor(sp) + 3.0)) - 0.5)), 0.10) * step(0.78, vhash(floor(sp) + 9.0)) * step(abs(p.x), 0.38) * step(0.45, p.y);
	if (a < 0.0 && bit < 0.5) discard;
	vec3 c = vec3(0.04, 0.34, 0.62); float b = fire(p * vec2(1.06, 1.12), t, 0.92), d = fire(p * vec2(1.10, 1.30), t, 0.80), e = fire(p * vec2(1.25, 1.75), t, 0.70);
	c = mix(c, vec3(0.08, 0.62, 0.92), step(0.012, b)); c = mix(c, vec3(0.30, 0.90, 1.0), step(0.040, d)); c = mix(c, vec3(0.86, 1.0, 1.0), step(0.075, e)); if (bit > 0.5 && a < 0.0) c = vec3(0.25, 0.85, 1.0);
	ALBEDO = mix(c, fog.rgb, fog.a * 0.55);
}
