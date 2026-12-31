shader_type spatial;
// One sheet of mist in the drop: flat washes with a brushed edge, sliding with the wind.
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
#include "common.gdshaderinc"
uniform float seed = 0.0; uniform float thick = 0.5; uniform float speed = 0.3;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = wp.xz * vec2(0.115, 0.21) - WIND * air_t * speed * 0.115 + seed;
	p += (vec2(vnoise(p * 1.7 + air_t * 0.02), vnoise(p * 1.7 + 9.0)) - 0.5) * 0.9;
	float n = vnoise(p) * 0.60 + vnoise(p * 2.7 + 3.0) * 0.28 + vnoise(p * 7.0) * 0.12;
	float a = smoothstep(0.50, 0.515, n), b = smoothstep(0.62, 0.63, n), day = clamp(daylight(vec3(wp.x, 0.0, wp.z)) * 1.1, 0.0, 1.0);
	float line = smoothstep(0.010, 0.004, abs(n - 0.507)) * step(0.45, vnoise(p * 5.0 + 2.0));     // a drawn contour, here and there
	vec3 c = mix(MIST, mix(MIST * 1.65, MIST * 2.08, b), day);
	ALBEDO = mix(c, MIST * 0.75, line * 0.8); ALPHA = max(a * thick, line * 0.5 * day);
	vec4 f = smoke(wp); ALBEDO = mix(ALBEDO, f.rgb, f.a); ALPHA = mix(ALPHA, 1.0, smoothstep(0.0, 0.6, f.a));
}
