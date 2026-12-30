shader_type spatial;
// A cold light on the tip of a bough: the drawn flame of wildfire.gdshader, gone pale and thin.
render_mode unshaded, cull_disabled, shadows_disabled;
#include "common.gdshaderinc"
varying flat float ph;
uniform float warm = 0.0;
uniform float tear = 0.0;       // 1: rounded below, for a light that hangs free
instance uniform float seed_ = 0.0;
void vertex() {
	ph = seed_ * 7.3; VERTEX *= length(MODEL_MATRIX[1].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}
float shape(vec2 p, float k, float t) {
	float foot = mix(0.50 + 0.80 * smoothstep(0.0, 0.25, p.y), 1.30 * sqrt(smoothstep(-0.02, 0.26, p.y)), tear); float sway = (vnoise(vec2(p.y * 2.0 - t * 1.5, 3.0 + k)) - 0.5) * 0.8 * p.y; float w = 0.60 * pow(max(1.0 - p.y / k, 0.0), 0.8) * foot * k;
	return w + min(1.0, p.y * 6.0 + 1.0 - tear) * (vnoise(vec2(p.x * 4.0 + k * 9.0, p.y * 4.0 - t * 2.8)) - 0.45) * 0.55 * (0.25 + p.y) * k - abs(p.x + sway);
}
void fragment() {
	float t = floor(air_t * 14.0 + ph) / 14.0 + ph; vec2 p = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y); float a = shape(p, 1.0, t), b = shape(p * vec2(1.35, 1.12), 0.76, t + 4.0), c = shape(p * vec2(1.8, 1.3), 0.56, t + 9.0);
	if (a < 0.0) discard;
	ALBEDO = c > 0.0 ? mix(vec3(1.20, 1.30, 1.30), vec3(1.30, 1.16, 0.80), warm) : b > 0.0 ? mix(vec3(0.42, 0.90, 1.10), vec3(1.10, 0.62, 0.18), warm) : mix(vec3(0.16, 0.42, 0.56), vec3(0.62, 0.24, 0.08), warm);
}
