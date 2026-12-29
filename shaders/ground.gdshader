shader_type spatial;
render_mode specular_disabled;
#include "common.gdshaderinc"
uniform sampler2D paint : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 uv = (wp.xz - vec2(-15.0, -14.0)) / vec2(30.0, 22.5);
	float day = daylight(wp);
	ALBEDO = texture(paint, uv).rgb * day; ROUGHNESS = 1.0;
	EMISSION = max(NIGHT * (1.0 - day), vec3(0.058));
}
void light() {
	if (LIGHT_IS_DIRECTIONAL) {
		DIFFUSE_LIGHT += LIGHT_COLOR / PI * smoothstep(0.42, 0.58, ATTENUATION);
	} else {
		float a = ATTENUATION * clamp(dot(NORMAL, LIGHT) * 1.6 + 0.15, 0.0, 1.0);
		float b = 0.30 * smoothstep(0.03, 0.055, a) + 0.35 * smoothstep(0.14, 0.18, a) + 0.45 * smoothstep(0.38, 0.43, a);
		DIFFUSE_LIGHT += LIGHT_COLOR / PI * mix(a, b, 0.45);
	}
}
