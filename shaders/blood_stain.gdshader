shader_type spatial;
// Stains on the floor, all in one MultiMesh. INSTANCE_CUSTOM: seed, birth time, seconds to live, size in metres.
render_mode specular_disabled, cull_disabled, depth_draw_never;
#include "common.gdshaderinc"
varying flat vec4 k; varying vec3 wp;
void vertex() { k = INSTANCE_CUSTOM; wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float h1(float x) { return fract(sin(x * 127.1 + 3.7) * 43758.5453); }
void fragment() {
	vec2 p = UV * 2.0 - 1.0; float s = k.x * 19.0; float age = floor((air_t - k.y) * 14.0) / 14.0;
	float grow = 1.0 - pow(1.0 - clamp(age * 5.0 + 0.25, 0.0, 1.0), 3.0); float left = 1.0 - smoothstep(k.z * 0.72, k.z, age);
	if (left <= 0.0) discard;
	float d = length(p) + (vnoise(p * 2.8 + s) - 0.5) * 0.85 + (vnoise(p * 8.0 - s) - 0.5) * 0.30 - 0.44 * grow;
	float line = clamp(0.020 / k.w, 0.015, 0.05);                 // the ink edge is as wide on a pool as on a drop
	for (int i = 0; i < 9; i++) {                                 // drops thrown out of the middle
		float h = h1(float(i) + s), g = h1(float(i) * 2.3 + s + 4.0), an = h * TAU; vec2 e = vec2(cos(an), sin(an));
		vec2 z = p - e * (0.50 + 0.36 * g) * grow; z = vec2(dot(z, e) * 0.38, z.x * e.y - z.y * e.x);
		d = min(d, length(z) - (0.014 + 0.042 * pow(h1(h * 9.0), 2.0)) * grow);
	}
	d += (1.0 - left) * 0.6; if (d > line) discard;
	float dry = smoothstep(0.5, 6.0, age);
	vec3 c = mix(vec3(0.43, 0.075, 0.080), vec3(0.33, 0.085, 0.080), dry);
	c = mix(c, c * 0.70, step(-0.075, d));                                     // darker rim
	c = mix(c, vec3(0.62, 0.15, 0.135), step(0.70, vnoise(p * vec2(3.0, 11.0) + s)) * step(d, -0.12) * (1.0 - smoothstep(0.6, 3.0, age)));   // wet strokes
	c = d > 0.0 ? INK : c; float day = daylight(wp); ALBEDO = c * day; EMISSION = max(NIGHT * (1.0 - day), vec3(0.055)); ROUGHNESS = 1.0;
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
}
void light() {
	float a = ATTENUATION; if (LIGHT_IS_DIRECTIONAL) a = smoothstep(0.42, 0.58, a);
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * a;
}
