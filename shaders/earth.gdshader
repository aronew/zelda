shader_type spatial;
render_mode specular_disabled;
// Farm ground painted from a picture of distances: r to the path, g to the tilled beds, b to the edge of the floor (48 steps to the unit).
#include "common.gdshaderinc"
uniform sampler2D zones : filter_linear, repeat_disable;
uniform vec2 size = vec2(76.0, 63.0);
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = wp.xz; float day = daylight(wp); vec3 z = (texture(zones, p / size).rgb * 255.0 - 128.0) / 48.0;
	float n1 = vnoise(p * 0.55), n2 = vnoise(p * 1.7 + 7.0), n3 = vnoise(p * 4.3 + 3.0), n4 = vnoise(p * 11.0);
	float rag = (n2 - 0.5) * 0.9 + (n3 - 0.5) * 0.45 + (n4 - 0.5) * 0.14;
	float turf = n1 * 0.60 + n2 * 0.28 + n3 * 0.12;                              // dry field: three flat washes with torn edges
	vec3 c = mix(vec3(0.375, 0.315, 0.200), vec3(0.330, 0.295, 0.175), step(0.47, turf)); c = mix(c, vec3(0.285, 0.262, 0.158), step(0.62, turf));
	float path = z.r + rag * 0.75; float worn = step(0.0, path);
	vec3 way = mix(vec3(0.515, 0.415, 0.285), vec3(0.560, 0.455, 0.315), step(0.52, n1 * 0.4 + n2 * 0.6)); way = mix(way, vec3(0.455, 0.360, 0.245), step(0.68, n2 * 0.55 + n3 * 0.45));
	c = mix(c, vec3(0.435, 0.355, 0.235), step(-0.26, path)); c = mix(c, way, worn);
	float bed = z.g + rag * 0.30;                                                // tilled rows run left to right
	float f = fract(p.y / 0.86 + (n2 - 0.5) * 0.16 + (n4 - 0.5) * 0.05); float row = abs(f - 0.5) * 2.0;     // 0 on the ridge, 1 in the furrow
	vec3 soil = mix(vec3(0.385, 0.275, 0.185), vec3(0.300, 0.212, 0.148), step(0.45, row + (n3 - 0.5) * 0.35)); soil = mix(soil, vec3(0.200, 0.142, 0.105), step(0.76, row + (n3 - 0.5) * 0.22));
	soil = mix(soil, INK, step(0.965, row + (n4 - 0.5) * 0.10) * step(0.32, n3)); c = mix(c, soil, step(0.0, bed));
	c = mix(c, vec3(0.150, 0.112, 0.082), smoothstep(0.05, 0.03, abs(bed)) * step(0.30, n3));
	float rim = z.b + (n3 - 0.5) * 0.35; c = mix(c, vec3(0.310, 0.275, 0.155), step(rim, 0.55)); c = mix(c, vec3(0.245, 0.215, 0.125), step(rim, 0.26));   // turf at the edge
	c = mix(c, c * 0.80, step(0.70, vnoise(p * 0.8 + 21.0) * 0.7 + n3 * 0.3));    // damp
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
