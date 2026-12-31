shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
#include "common.gdshaderinc"
varying flat float gale;
void vertex() {
	gale = gust_at(MODEL_MATRIX[3].xz);
	mat4 b = mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = VIEW_MATRIX * b;
}
float shape(vec2 p, float k, float t) {      // p.x -1..1, p.y 0..1 upward
	float sway = (vnoise(vec2(p.y * 2.2 - t * 1.9, 3.0 + k)) - 0.5) * 0.9 * p.y;
	float w = (0.62 * pow(max(1.0 - p.y / k, 0.0), 0.75)) * (0.55 + 0.75 * smoothstep(0.0, 0.22, p.y)) * k;
	float lick = (vnoise(vec2(p.x * 4.0 + k * 9.0, p.y * 4.0 - t * 3.4)) - 0.45) * 0.75 * (0.25 + p.y);
	return w + lick * k - abs(p.x + sway);
}
void fragment() {
	float t = floor(air_t * 14.0) / 14.0;       // drawn on twos, like cel animation
	vec2 p = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y); p.x -= gale * p.y * (0.75 + 0.15 * sin(t * 17.0)); p.y *= 1.0 + gale * 0.22;
	float a = shape(p, 1.0, t) - 1.2 * smoothstep(0.80, 1.0, 1.0 - UV.y), b = shape(p * vec2(1.25, 1.1), 0.78, t + 4.0), c = shape(p * vec2(1.6, 1.25), 0.60, t + 9.0);
	if (a < 0.0) discard;
	vec3 col = vec3(0.93, 0.34, 0.10);
	if (b > 0.0) col = vec3(1.05, 0.60, 0.16);
	if (c > 0.0) col = vec3(1.12, 0.90, 0.42);
	ALBEDO = col;
}
