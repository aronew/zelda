shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
#include "common.gdshaderinc"
uniform float power = 1.0; varying vec4 fog;
uniform float flicker = 0.08;
void vertex() { fog = smoke((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz); }
void fragment() {
	float f = 1.0 + flicker * sin(TIME * 5.0) + flicker * 0.6 * sin(TIME * 13.7);
	vec3 c = COLOR.rgb;
	ALBEDO = mix(mix(c * 0.32, c * 1.12 * f, clamp(power, 0.0, 3.0)), fog.rgb, fog.a * 0.85);
}
