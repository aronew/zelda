shader_type spatial;
// Light in misty air: round a flame, over a rift. All of one kind in one stroke. COLOR: which light, INSTANCE_CUSTOM: width, height, seed, how much it breathes.
render_mode unshaded, cull_disabled, shadows_disabled, blend_add, depth_draw_never;
#include "common.gdshaderinc"
varying vec3 c; varying flat vec4 k;
void vertex() { k = INSTANCE_CUSTOM; c = COLOR.rgb; vec4 o = MODEL_MATRIX[3]; vec4 f = smoke(o.xyz); c *= 1.0 - 0.6 * f.a; MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * k.x, INV_VIEW_MATRIX[1] * k.y, INV_VIEW_MATRIX[2], o); }
void fragment() {
	vec2 p = UV * 2.0 - 1.0; float d = length(p); float t = air_t; float n = mix(1.0, 0.45 + 1.1 * vnoise(vec2(p.x * 1.6 + k.z, p.y * 1.4 + t * 0.35 + k.z)), k.w); float f = 1.0 + (0.07 * sin(t * 7.0 + k.z) + 0.05 * sin(t * 17.0 + k.z)) * (1.0 - k.w);
	ALBEDO = c * pow(max(1.0 - d, 0.0), 1.8) * n * f;
}
