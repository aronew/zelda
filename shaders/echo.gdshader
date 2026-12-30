shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;
// Someone the light remembers: pale gold, drawn in from the feet, coming apart at the edges like burning paper.
#include "common.gdshaderinc"
uniform float life = 0.0; uniform float line = 0.0; uniform float seed = 0.0; uniform vec3 warm = vec3(1.0, 1.0, 1.0);
varying vec3 wp;
void vertex() { VERTEX.x += sin(air_t * 2.0 + VERTEX.y * 5.0 + seed) * 0.010; wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float n = vnoise(vec2(wp.x * 5.0 + seed, wp.y * 5.0 - air_t * 0.55)) * 0.62 + vnoise(vec2(wp.x * 13.0, wp.y * 13.0 - air_t * 1.2)) * 0.38;
	float hold = life * 1.75 - wp.y * 0.36 - n * 0.62 - 0.02; if (hold < 0.0) discard;
	float l = dot(COLOR.rgb, vec3(0.333)); float face = clamp(dot(NORMAL, normalize(vec3(-0.35, 0.75, 0.55))), 0.0, 1.0);
	vec3 c = mix(vec3(0.44, 0.27, 0.12), vec3(0.98, 0.80, 0.47), clamp(l * (0.62 + 0.55 * step(0.52, face)), 0.0, 1.0)); c += vec3(0.35, 0.25, 0.10) * step(1.1, l);
	c = mix(c, vec3(0.17, 0.095, 0.05), line); c = mix(vec3(1.25, 0.82, 0.36), c, smoothstep(0.0, 0.10, hold));
	ALBEDO = c * warm * (0.90 + 0.10 * vnoise(vec2(air_t * 3.0, seed)));
}
