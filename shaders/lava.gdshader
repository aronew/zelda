shader_type spatial;
// The river of fire under Hell: one painted picture (art/paint/paint_lava.py), pushed about slowly, and it burns brightest where it meets stone.
render_mode unshaded, cull_disabled, shadows_disabled;
#include "common.gdshaderinc"
uniform sampler2D river : filter_linear_mipmap, repeat_enable;
uniform sampler2D shore : filter_linear, repeat_disable;     // how far it is to the next stone, 6 units at most
uniform vec4 map = vec4(0.0, 0.0, 1.0, 1.0);                 // corner and size of that picture
uniform vec4 alive = vec4(0.0, 0.0, 1000.0, 1000.0);         // it goes out towards the edge of this: middle, half widths
uniform vec4 dead = vec4(0.0);                               // along the way up it cools to black crust: left of x, from z, to z, and whether at all
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = wp.xz; float t = air_t; vec2 push = vec2(vnoise(p * 0.33 + t * 0.045), vnoise(p * 0.33 + 9.0 - t * 0.040)) - 0.5; vec2 q = p + push * 1.5 + vec2(0.13, 0.06) * t;
	vec3 c = texture(river, q / 10.0).rgb; vec2 u = (p - map.xy) / map.zw; bool in_ = u.x > 0.0 && u.y > 0.0 && u.x < 1.0 && u.y < 1.0; float s = in_ ? texture(shore, u).r * 6.0 : 6.0;
	float ragged = vnoise(p * 1.3 + push * 2.0 + t * 0.10) * 0.62 + vnoise(p * 3.6 - t * 0.12) * 0.38; float hot = vnoise(p * 0.42 + 21.0 + t * 0.03);
	float wide = mix(-0.10, 0.34, smoothstep(0.36, 0.68, hot)); float band = s + (ragged - 0.5) * 0.95 - wide; float hole = smoothstep(0.62, 0.68, vnoise(p * vec2(2.4, 3.6) + 40.0)) * smoothstep(-0.34, -0.12, band);
	c = mix(c, vec3(0.850, 0.400, 0.165), smoothstep(0.20, 0.17, band) * 0.9); c = mix(c, vec3(0.935, 0.570, 0.200), smoothstep(0.08, 0.05, band) * (1.0 - hole)); c = mix(c, vec3(0.985, 0.725, 0.270), smoothstep(-0.05, -0.08, band) * (1.0 - hole)); c = mix(c, vec3(1.0, 0.820, 0.390), smoothstep(-0.26, -0.30, band));
	float ash = dead.w * (1.0 - smoothstep(dead.x, dead.x + 8.0, p.x + (ragged - 0.5) * 5.0)) * smoothstep(dead.y, dead.z, p.y + (vnoise(p * 0.35 + 3.0) - 0.5) * 9.0); float vein = smoothstep(0.30, 0.85, c.g);
	c = mix(c, vec3(0.070, 0.066, 0.078) * (0.78 + 0.44 * ragged), clamp(ash * 1.9 - vein * 0.8, 0.0, 1.0) * smoothstep(0.0, 0.12, ash)); c *= mix(1.0, 0.72, ash);
	c *= 1.0 + 0.07 * sin(t * 0.8 + 7.0 * vnoise(p * 0.25)); vec2 e = (p - alive.xy) / alive.zw; float day = daylight(vec3(p.x, 0.0, p.y));
	vec4 fog = smoke(wp); fog.a = max(fog.a, smoothstep(0.55, 1.05, length(e))); ALBEDO = mix(c * mix(0.55, 1.0, day), fog.rgb, fog.a);
}
