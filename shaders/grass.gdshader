shader_type spatial;
render_mode unshaded, cull_disabled;
#include "common.gdshaderinc"
global uniform vec3 hero_pos;
varying vec3 wp;
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; float h = UV.y * UV.y;
	w.x += (sin(twos() * 1.9 + w.x * 1.1 + w.z) * 0.05 + sin(twos() * 4.3 + w.x * 3.0) * 0.015) * h;
	float g = gust_at(w.xz); w.xz += (WIND * g * (0.24 + 0.07 * sin(twos() * 12.0 + w.x * 4.0)) + ring_push(w.xz) * 0.45) * h; w.y -= g * 0.07 * h;
	vec2 d = w.xz - hero_pos.xz; float l = length(d);
	w.xz += d / max(l, 0.05) * smoothstep(0.85, 0.1, l) * 0.34 * h; w.y -= smoothstep(0.85, 0.1, l) * 0.16 * h;
	wp = w; VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.0)).xyz;
}
void fragment() { ALBEDO = mix(INK, COLOR.rgb, daylight(wp)); }
