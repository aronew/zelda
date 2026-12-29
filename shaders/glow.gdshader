shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
#include "common.gdshaderinc"
uniform float power = 1.0;
uniform float flicker = 0.08;
void fragment() {
	float f = 1.0 + flicker * sin(TIME * 5.0) + flicker * 0.6 * sin(TIME * 13.7);
	vec3 c = COLOR.rgb;
	ALBEDO = mix(c * 0.32, c * 1.12 * f, clamp(power, 0.0, 3.0));
}
