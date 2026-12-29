shader_type spatial;
render_mode specular_disabled;
// Paving built from any floor plan: slab colour per face, washes and grain from noise. The ink lines are real strokes.
#include "common.gdshaderinc"
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = wp.xz; float day = daylight(wp);
	float wash = vnoise(p * 0.55) * 0.5 + vnoise(p * 1.4 + 7.0) * 0.3 + vnoise(p * 3.8) * 0.2;
	float stain = vnoise(p * 0.9 + 31.0) * 0.7 + vnoise(p * 3.3 + 9.0) * 0.3;
	vec3 c = COLOR.rgb * (0.86 + 0.24 * wash) * (1.0 - 0.075 * smoothstep(0.60, 0.62, stain));
	c *= 0.985 + 0.03 * vhash(floor(p * 70.0));
	ALBEDO = c * day; ROUGHNESS = 1.0; EMISSION = max(NIGHT * (1.0 - day), vec3(0.058));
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
