shader_type spatial;
// Fog that lies on the ground, one sheet of it; three or four of them over each other make it deep. It creeps with the wind, and it parts round whoever walks through.
// The map says how thick it is where, and what light is in it (art/blender/build_yard.py, build_hell.py).
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
#include "common.gdshaderinc"
global uniform vec3 hero_pos;
uniform sampler2D map : filter_linear, repeat_disable;
uniform sampler2D waves : filter_linear_mipmap, repeat_enable;          // assets/yard/noise.png: red torn, green and blue slow; sixteen waves to a picture. A picture, because reckoning it out for every point of every sheet is a lot of work for a small machine
uniform vec4 where;                       // corner and size of the map
uniform float high = 0.1;                 // how high up this sheet lies, 0 to 1: the higher, the thinner
uniform float strong = 1.0;
varying vec3 wp; varying vec4 far_;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; far_ = smoke(wp); }
void fragment() {
	vec4 m = texture(map, (wp.xz - where.xy) / where.zw); if (m.a < 0.01) discard;
	float bank = smoothstep(0.50, 0.72, texture(waves, (wp.xz * vec2(0.075, 0.11) - WIND * air_t * 0.022 + 40.0) / 16.0).g); m.a = min(1.0, m.a + 0.42 * bank * smoothstep(0.12, 0.30, m.a));          // now and then a whole bank of it drifts over the way
	float s = high * 17.0; vec2 p = wp.xz * vec2(0.20, 0.34) - WIND * air_t * (0.055 + 0.03 * high) + s; p += (texture(waves, (p * 1.3 + air_t * 0.027) / 16.0).gb - 0.5) * 1.5;
	vec4 k = texture(waves, p / 16.0); float n = k.r;
	vec2 to = wp.xz - hero_pos.xz; float d = length(to * vec2(1.0, 1.15)) + (n - 0.5) * 1.6; float part = smoothstep(0.5, 2.5, d);
	float a = smoothstep(0.40 + 0.14 * high, 0.62 + 0.14 * high, n + 0.26 * (m.a - 0.5)); a = mix(a, step(0.5, a), 0.10) * m.a * mix(0.22, 1.0, part) * strong * (0.92 - 0.30 * high);
	vec3 c = m.rgb * (0.80 + 0.50 * smoothstep(0.35, 0.62, k.g)) * mix(0.42, 1.0, 1.0 - smoothstep(0.50, 1.12, length((wp.xz - day_zone.xy) / day_zone.zw)));
	vec4 f = smoke(wp); ALBEDO = mix(c, f.rgb, f.a * 0.8); ALPHA = clamp(a, 0.0, 0.92) * (1.0 - 0.35 * f.a);
}
