shader_type spatial;
// Standing wheat: rolls with the gust, parts around whoever wades through, and is stubble once cut. INSTANCE_CUSTOM.x: 1 cut.
render_mode specular_disabled, cull_disabled;
#include "common.gdshaderinc"
global uniform vec3 hero_pos;
uniform vec4 movers[6];           // x, z, radius, 0
varying vec3 wp; varying float body; varying flat float cut; varying float tall; varying flat float shine;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz; cut = INSTANCE_CUSTOM.x; body = UV2.x; tall = UV.y;
	vec3 v = VERTEX; if (cut > 0.5) { v.y = min(v.y, 0.17); v.x *= 1.25; };
	vec3 w = (MODEL_MATRIX * vec4(v, 1.0)).xyz; float h = clamp(v.y, 0.0, 1.0); h *= h;
	float g = gust_at(o.xz), t = twos(); float wave = sin(dot(o.xz, WIND) * 0.9 - t * 1.6) * 0.5 + sin(dot(o.xz, WIND) * 2.1 - t * 2.7 + o.z) * 0.25;
	w.xz += WIND * (0.07 * wave + g * (0.42 + 0.10 * sin(t * 11.0 + o.x * 3.0))) * h; w.xz += ring_push(o.xz) * 0.45 * h; w.y -= g * 0.16 * h;
	vec2 d = w.xz - hero_pos.xz; float l = length(d); float k = smoothstep(0.95, 0.15, l); w.xz += d / max(l, 0.05) * k * 0.50 * h; w.y -= k * 0.34 * h;
	for (int i = 0; i < 6; i++) { d = w.xz - movers[i].xy; l = length(d); k = smoothstep(movers[i].z, 0.1, l) * step(0.01, movers[i].z); w.xz += d / max(l, 0.05) * k * 0.42 * h; w.y -= k * 0.26 * h; }
	shine = 0.98 + 0.24 * wave + 0.40 * g;
	wp = w; VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.0)).xyz;
}
void fragment() {
	if (cut > 0.5 && (tall > 0.42 || body < 0.5)) discard;                       // stubble: pale ends, no outline
	float day = daylight(wp); vec3 c = COLOR.rgb * (cut > 0.5 ? 0.92 : tall < 0.30 ? 0.42 : (tall < 0.58 ? 0.68 : clamp(shine, 0.82, 1.45)));
	ALBEDO = mix(INK, c * day, step(0.5, body)); ROUGHNESS = 1.0; EMISSION = max(NIGHT * (1.0 - day), vec3(0.055)) * step(0.5, body); NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
}
void light() {
	float a = ATTENUATION; if (LIGHT_IS_DIRECTIONAL) a = smoothstep(0.42, 0.58, a);
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * a;
}
