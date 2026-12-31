shader_type spatial;
render_mode specular_disabled, cull_back;
#include "common.gdshaderinc"
uniform float flash : hint_range(0, 1) = 0.0;
uniform vec4 flash_color : source_color = vec4(1.0, 0.95, 0.88, 1.0);
uniform float lift = 0.0;           // characters stay readable in the dark
uniform float own = 0.0;            // small pale things have a little light of their own: the shade never swallows them
uniform float rim = 0.0;            // a hard edge of light along whatever faces up: a black thing on dark ground still has a shape
uniform vec3 rim_col = vec3(0.50, 0.74, 0.84);
varying vec3 wp; varying vec4 fog;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; fog = smoke(wp);
	if (tree_bend > 0.0) VERTEX += lean(wp) - wp;      // trees are never rotated or scaled
}
void fragment() {
	float day = max(daylight(wp), lift);
	vec3 c = COLOR.rgb;
	c *= 0.93 + 0.14 * vnoise(wp.xz * 2.6 + wp.y * 3.1);
	ALBEDO = c * day * (1.0 - flash);
	ROUGHNESS = 1.0;
	float deep = sunk(wp.y); ALBEDO *= 1.0 - deep;
	EMISSION = mix(max(NIGHT * (1.0 - day), vec3(0.058)), MIST, deep) + c * own * (1.0 - deep) + flash_color.rgb * flash;
	if (rim > 0.0) { vec3 n = normalize(NORMAL); EMISSION += rim_col * rim * smoothstep(0.52, 0.60, 1.0 - abs(dot(n, normalize(VIEW)))) * smoothstep(0.10, 0.30, n.y) * (1.0 - deep) * (1.0 - flash); }
	ALBEDO *= 1.0 - fog.a; EMISSION = mix(EMISSION, fog.rgb, fog.a);
}
void light() {
	float d = dot(NORMAL, LIGHT);
	if (LIGHT_IS_DIRECTIONAL) {
		float s = smoothstep(0.42, 0.58, ATTENUATION);
		DIFFUSE_LIGHT += LIGHT_COLOR / PI * (0.07 + s * 0.17 * smoothstep(0.05, 0.09, d) + s * 0.72 * smoothstep(0.52, 0.57, d));
	} else {
		float a = ATTENUATION * smoothstep(-0.15, 0.25, d);
		float b = 0.30 * smoothstep(0.03, 0.05, a) + 0.35 * smoothstep(0.14, 0.17, a) + 0.45 * smoothstep(0.38, 0.42, a);
		DIFFUSE_LIGHT += LIGHT_COLOR / PI * mix(a, b, 0.7);
	}
}
