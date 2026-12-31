shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// What lies at the bottom of the rifts among the graves: red, and slow. COLOR.r: how far it is to the wall; COLOR.g: 0 where it goes over into the mist.
#include "common.gdshaderinc"
varying vec3 w; varying vec4 fog; varying float mid; varying float red;
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; fog = smoke(w); mid = COLOR.r; red = COLOR.g; }
void fragment() {
	vec2 p = w.xz * vec2(0.34, 0.80) + vec2(air_t * 0.05, -air_t * 0.035); p += (vec2(vnoise(p * 1.4), vnoise(p * 1.4 + 9.0)) - 0.5) * 0.8; float n = vnoise(p) * 0.55 + vnoise(p * 2.3 + 4.0) * 0.30 + vnoise(p * 5.1 - air_t * 0.12) * 0.15; float k = n * 0.92 + mid * 0.16;
	vec3 c = mix(vec3(0.150, 0.045, 0.095), vec3(0.290, 0.055, 0.125), smoothstep(0.30, 0.42, k)); c = mix(c, vec3(0.520, 0.090, 0.180), smoothstep(0.56, 0.66, k)); c = mix(c, vec3(0.86, 0.20, 0.27), smoothstep(0.80, 0.86, k));
	c = mix(c, mix(fog.rgb, vec3(0.62, 0.16, 0.36), 0.45), fog.a * 0.85); ALBEDO = mix(mix(MIST * 1.3, fog.rgb, fog.a), c, red);
}
