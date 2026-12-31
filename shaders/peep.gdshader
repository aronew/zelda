shader_type spatial;
// Two red eyes in the dark between the graves. They blink, and when you come near they are not there any more.
render_mode unshaded, cull_disabled, shadows_disabled, blend_add, depth_draw_never;
#include "common.gdshaderinc"
global uniform vec3 hero_pos;
varying flat float open_; varying flat float s;
void vertex() {
	vec4 o = MODEL_MATRIX[3]; s = INSTANCE_CUSTOM.y; float t = air_t * 0.23 + s; float b = fract(t); open_ = smoothstep(0.0, 0.03, b) * (1.0 - smoothstep(0.62, 0.65, b)) * (1.0 - smoothstep(0.02, 0.0, abs(fract(air_t * 0.31 + s * 3.0) - 0.5)));
	open_ *= smoothstep(4.2, 5.4, distance(o.xz, hero_pos.xz)); float z = INSTANCE_CUSTOM.x; MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * z, INV_VIEW_MATRIX[1] * z, INV_VIEW_MATRIX[2], vec4(o.xyz + (INV_VIEW_MATRIX[2].xyz) * 0.9, 1.0));
}
void fragment() {
	vec2 p = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y * 2.0); p.x = abs(p.x) - 0.42; float y = p.y * 1.0 - p.x * 0.55; float a = 1.0 - smoothstep(0.0, 0.10, abs(y) + max(0.0, abs(p.x) - 0.20) * 0.8 - 0.10 * open_);
	float g = exp(-dot(p, p) * 9.0) * 0.45; if (open_ < 0.02) discard;
	ALBEDO = (vec3(1.0, 0.16, 0.12) * a + vec3(0.9, 0.05, 0.08) * g) * open_;
}
