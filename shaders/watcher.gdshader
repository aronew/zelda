shader_type spatial;
// Somebody stands there between the graves, in the fog, and looks. A black shape: a hood, a crooked neck, arms that are too long. Come near, and it sinks away.
render_mode unshaded, cull_disabled, shadows_disabled;
#include "common.gdshaderinc"
global uniform vec3 hero_pos;
varying flat vec4 who; varying vec4 fog; varying float here;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz; float s = INSTANCE_CUSTOM.y; float k = INSTANCE_CUSTOM.x; float d = distance(o.xz, hero_pos.xz); here = smoothstep(5.6, 8.4, d);
	VERTEX *= k; VERTEX.y -= (1.0 - here) * 1.6; VERTEX.x += 0.10 * sin(air_t * 0.5 + s * 20.0) * max(VERTEX.y, 0.0) * 0.4;
	float look = clamp((hero_pos.x - o.x) / 9.0, -1.0, 1.0); who = vec4(s, look, s > 0.5 ? 1.0 : -1.0, fract(s * 7.31)); vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; fog = smoke(w);
}
float seg(vec2 p, vec2 a, vec2 b, float ra, float rb) { vec2 q = b - a; float h = clamp(dot(p - a, q) / dot(q, q), 0.0, 1.0); return length(p - a - q * h) - mix(ra, rb, h); }
float melt(float a, float b, float k) { float h = clamp(0.5 + 0.5 * (b - a) / k, 0.0, 1.0); return mix(b, a, h) - k * h * (1.0 - h); }
void fragment() {
	vec2 p = vec2((UV.x - 0.5) * 2.6, (1.0 - UV.y) * 3.6 - 0.05); float e = who.z; float tilt = e * (0.22 + 0.30 * who.w) + 0.10 * who.y; float t = air_t * 0.7 + who.x * 30.0;
	float hem = vnoise(vec2(p.x * 7.0 + who.x * 40.0, t * 0.30)) * 0.55 + vnoise(vec2(p.x * 17.0, 3.0)) * 0.22; float body = seg(p, vec2(0.0, 2.10), vec2(e * 0.06, 0.55), 0.30, 0.56 + 0.05 * sin(t));
	vec2 neck = vec2(e * 0.03, 2.30); vec2 head = neck + vec2(sin(tilt) * 0.42, 0.40); vec2 r = mat2(vec2(cos(tilt), -sin(tilt)), vec2(sin(tilt), cos(tilt))) * (p - head); r.x += 0.10 * r.y * e; float hood = length(r * vec2(1.0, 0.80)) - 0.255; hood = min(hood, melt(seg(r, vec2(0.0, 0.08), vec2(-e * 0.20, 0.26), 0.17, 0.09), seg(r, vec2(-e * 0.20, 0.26), vec2(-e * 0.40, 0.10), 0.08, 0.015), 0.06));
	float x = melt(body, melt(hood, seg(p, neck - vec2(0.0, 0.2), head, 0.13, 0.12), 0.08), 0.12);
	float sw = 0.10 * sin(t * 0.8); vec2 el = vec2(e * 0.62, 1.35), hd = vec2(e * (0.56 + sw), 0.52); x = min(x, melt(seg(p, vec2(e * 0.24, 2.12), el, 0.12, 0.075), seg(p, el, hd, 0.075, 0.045), 0.05));
	for (int i = 0; i < 4; i++) x = min(x, seg(p, hd, hd + vec2(float(i - 1) * 0.055 + 0.02 * sin(t + float(i)), -0.34 + 0.04 * abs(float(i) - 1.5)), 0.026, 0.006));
	el = vec2(-e * 0.50, 1.45); x = min(x, seg(p, vec2(-e * 0.22, 2.12), el, 0.12, 0.09));
	x += 0.012 * (vnoise(p * 9.0) - 0.5); if (x > 0.0 || p.y < 0.25 + hem * 0.9 && abs(p.x) < 0.75 && x > -9.0 && p.y < 0.25 + hem) discard;
	vec3 c = mix(vec3(0.050, 0.038, 0.062), vec3(0.150, 0.115, 0.190), smoothstep(-0.055, -0.012, x) * smoothstep(-0.2, 0.4, p.x * -1.0 + 0.3)); c += 0.022 * smoothstep(0.52, 0.60, vnoise(vec2(p.x * 9.0 + sin(p.y * 2.0), p.y * 0.8)));
	vec2 q = r - vec2(who.y * 0.09, -0.02); q.x = abs(q.x) - 0.085; float blink = smoothstep(0.03, 0.05, abs(fract(air_t * 0.17 + who.x * 5.0) - 0.5)); float eye = 1.0 - smoothstep(0.012, 0.034, length(q * vec2(1.0, 1.0 + 6.0 * (1.0 - blink)))); c = mix(c, vec3(0.86, 0.93, 0.90), eye * 0.9); c += vec3(0.10, 0.14, 0.15) * exp(-dot(q, q) * 160.0) * blink;
	float low = smoothstep(1.25, 0.10, p.y) * (0.55 + 0.45 * vnoise(vec2(p.x * 2.0 - t * 0.4, p.y * 3.0))); ALBEDO = mix(mix(c, fog.rgb * 0.8, fog.a * 0.75), mix(MIST, fog.rgb, 0.5) * 0.9, low);
}
