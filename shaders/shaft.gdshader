shader_type spatial;
// Light that falls in from far above, cold and full of dust.
render_mode unshaded, cull_disabled, shadows_disabled, blend_add, depth_draw_never;
#include "common.gdshaderinc"
uniform vec4 tint : source_color = vec4(0.30, 0.44, 0.66, 1.0);
void vertex() { MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], vec4(0.0, 1.0, 0.0, 0.0), vec4(0.0, 0.0, 1.0, 0.0), MODEL_MATRIX[3]); }
void fragment() {
	float y = 1.0 - UV.y; float wide = mix(0.92, 0.34, y); float x = (UV.x * 2.0 - 1.0) / wide; float t = air_t;
	float a = pow(max(1.0 - abs(x), 0.0), 0.8) * smoothstep(0.0, 0.10, y) * mix(0.55, 1.0, y) * smoothstep(1.0, 0.86, y);
	a *= 0.62 + 0.30 * vnoise(vec2(x * 3.2 + t * 0.05, y * 0.7 - t * 0.02)) + 0.22 * vnoise(vec2(x * 9.0 - t * 0.04, y * 1.4));
	vec2 q = vec2(x * wide * 9.0 + 0.6 * sin(t * 0.4 + y * 5.0), y * 26.0 + t * 0.9); float bit = step(length(fract(q) - 0.5 - 0.3 * (vec2(vhash(floor(q)), vhash(floor(q) + 3.0)) - 0.5)), 0.055) * step(0.72, vhash(floor(q) + 9.0));
	ALBEDO = tint.rgb * (a * 0.62 + bit * a * 1.2);
}
