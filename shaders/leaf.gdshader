shader_type spatial;
render_mode specular_disabled, cull_disabled;
#include "common.gdshaderinc"
uniform float sway = 0.03;
global uniform vec3 hero_pos;
varying vec3 wp; varying float body;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz; body = UV2.x;
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float g = gust_at(o.xz); float t = twos() * (1.7 + 0.0) + o.x * 1.3 + o.z * 0.9;
	float near = smoothstep(1.1, 0.2, distance(o.xz, hero_pos.xz));
	w += vec3(sin(t), 0.35 * sin(t * 1.4 + 1.0), cos(t * 0.8)) * sway * (0.4 + UV.y) * (1.0 + near * 2.5 + g * 1.5);
	vec2 r = ring_push(o.xz); float f = sway > 0.0 ? (0.3 + UV.y) : 0.0;
	w += (vec3(WIND.x, 0.25, WIND.y) * g * (0.07 + 0.05 * sin(twos() * 11.0 + o.x * 5.0 + o.z * 3.0)) + vec3(r.x, 0.3 * length(r), r.y) * 0.22) * f;
	wp = w; VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.0)).xyz;
}
void fragment() {
	float day = daylight(wp);
	vec3 c = COLOR.rgb; c *= UV.x > 0.5 ? 1.0 : 0.80;      // folded along the midrib
	float vein = smoothstep(0.022, 0.008, abs(UV.x - 0.5)) * step(UV.y, 0.72);
	c = mix(c, vec3(0.16, 0.07, 0.07), vein * 0.75);
	float deep = sunk(wp.y * 1.3); ALBEDO = mix(INK, c * day, step(0.5, body)) * (1.0 - deep); ROUGHNESS = 1.0;
	EMISSION = mix(max(NIGHT * (1.0 - day), vec3(0.055)) * step(0.5, body), MIST, deep); NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
}
void light() {
	float a = ATTENUATION; if (LIGHT_IS_DIRECTIONAL) a = smoothstep(0.42, 0.58, a);
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * a;
}
