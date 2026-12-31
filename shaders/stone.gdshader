shader_type spatial;
render_mode unshaded, cull_disabled, skip_vertex_transform, shadows_disabled;
// One of very many: stone, its black outline and its ink lines in one piece (art/blender/build_stones.py), so that a whole crowd of them is one stroke for the machine.
// UV.y: 0 a line, 0.5 stone, 0.75 something that glows, 1 the outline. INSTANCE_CUSTOM: how much of the nearest blue flame falls on it, from where, how much red from the nearest rift, and from where.
#include "common.gdshaderinc"
global uniform vec3 hero_pos;
uniform vec3 cold : source_color = vec3(0.22, 0.86, 1.0);
uniform vec3 hot : source_color = vec3(1.0, 0.13, 0.20);
uniform vec3 tint = vec3(1.0);
uniform sampler2D fog_map : filter_linear, repeat_disable, hint_default_transparent;          // where the fog lies: the foot of every stone stands in it (fog.gdshader)
uniform vec4 fog_where = vec4(0.0, 0.0, 1.0, 1.0);
uniform float gloom = 0.0;                // how much darker than by day
uniform float alive = 0.0;                // it moves: a hand out of the ground. It gropes about, and is gone when you come near
varying vec4 low;
varying vec3 c; varying vec4 fog; varying float kind; varying vec3 at; varying float side_;
void vertex() {
	if (alive > 0.5) {
		vec3 o = MODEL_MATRIX[3].xyz; float s = fract(o.x * 0.713 + o.z * 0.371) * TAU; float up = smoothstep(2.5, 4.4, distance(o.xz, hero_pos.xz)) * smoothstep(-0.85, -0.35, sin(air_t * 0.21 + s)); float y = max(VERTEX.y, 0.0);
		VERTEX.xz += vec2(sin(air_t * 1.1 + s + y * 1.4), cos(air_t * 0.8 + s * 2.0 + y)) * 0.13 * y * y; VERTEX.y -= (1.0 - up) * 1.75;
	}
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; vec3 n = normalize(mat3(MODEL_MATRIX) * NORMAL); fog = smoke(w); kind = UV.y; at = VERTEX; side_ = abs(NORMAL.y) > 0.6 ? 1.0 : 0.0; vec3 v = (VIEW_MATRIX * vec4(w, 1.0)).xyz;
	if (UV.y < 0.25) {                             // a stroke of the pen: it always shows you its flat side
		float th = (UV2.x - 0.5) * TAU, ph = (UV2.y - 0.5) * PI; vec3 t = mat3(VIEW_MATRIX) * mat3(MODEL_MATRIX) * vec3(cos(ph) * cos(th), sin(ph), cos(ph) * sin(th)); vec3 to = normalize(-v); vec3 s = cross(t, to); float l = length(s);
		v += (l > 0.001 ? s / l : vec3(0.0)) * (UV.x - 0.5) * length(MODEL_MATRIX[1].xyz) + to * 0.03;
	}
	c = COLOR.rgb * tint;
	if (UV.y > 0.4 && UV.y < 0.6) {
		vec4 k = INSTANCE_CUSTOM; float f = 1.0 + 0.10 * sin(air_t * 7.0 + w.x * 1.7) + 0.06 * sin(air_t * 17.0 + w.z);
		float a = k.y * TAU; float d = clamp(dot(n, normalize(vec3(cos(a), 0.30, sin(a)))) * 0.85 + 0.15, 0.0, 1.0); c += (COLOR.rgb * 1.05 + 0.03) * cold * k.x * d * f;
		a = k.w * TAU; d = clamp(dot(n, normalize(vec3(cos(a), -0.55, sin(a)))) * 0.8 + 0.2, 0.0, 1.0) * exp(-max(w.y, 0.0) / 1.3); c += (COLOR.rgb * 0.9 + 0.06) * hot * k.z * d;
	}
	low = textureLod(fog_map, (w.xz - fog_where.xy) / fog_where.zw, 0.0); float roll = vnoise(w.xz * vec2(0.5, 0.8) - WIND * air_t * 0.14); low.a *= smoothstep(0.55 + 0.9 * roll, -0.05, w.y) * (0.20 + 0.95 * roll); low.rgb *= mix(0.42, 1.0, daylight(w));
	c *= mix(0.62 - 0.34 * gloom, 1.0 - 0.14 * gloom, daylight(w)); c *= 1.0 - 0.74 * smoothstep(4.2, 8.6, w.z - hero_pos.z) * smoothstep(-0.2, 0.5, w.y);          // whatever stands between you and the eye is black
	VERTEX = v; NORMAL = normalize(-v);
}
void fragment() {
	if (kind > 0.4) {
		if (!FRONT_FACING) discard;
		if (kind < 0.6) { vec2 p = side_ > 0.5 ? at.xz * vec2(2.4, 3.6) : at.xy * vec2(4.6, 1.6); vec3 q = c * (0.84 + 0.20 * vnoise(p) + 0.12 * vnoise(p * 3.1 + 5.0)); ALBEDO = mix(q, fog.rgb * 0.66, fog.a); }
		else if (kind < 0.85) ALBEDO = mix(c, fog.rgb, fog.a * 0.5);
		else ALBEDO = mix(INK, fog.rgb * 0.56, fog.a);
	} else ALBEDO = mix(c, fog.rgb * 0.58, fog.a);
	ALBEDO = mix(ALBEDO, low.rgb, clamp(low.a, 0.0, 0.9) * (1.0 - fog.a));
}
