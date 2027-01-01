shader_type spatial;
// Something is about to happen here. lane 0: a round shadow that grows until it lands. lane 1: the road of a charge, filling from its feet. fan: half the angle of a wide piece of the ground before somebody who stands in the middle.
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
#include "common.gdshaderinc"
uniform float life = 0.0; uniform float lane = 0.0; uniform float size = 1.0; uniform float set_ = 0.0; uniform float fan = 0.0;
void fragment() {
	vec2 p = (UV - 0.5) * 2.0; vec3 cold = vec3(0.50, 0.92, 1.08); float a = 0.0; vec3 c = INK;
	if (fan > 0.0) {
		float r = length(p); float w = abs(atan(p.x, p.y)); float rough = (vnoise(vec2(r * size * 1.6, w * 3.0)) - 0.5) * 0.05; float out_ = r + (vnoise(vec2(atan(p.x, p.y) * 7.0, 3.0)) - 0.5) * 0.05;
		float inside = step(w, fan) * step(out_, 0.95) * step(0.10, r); float hatch = step(0.56, fract(r * size * 1.05 + w * 1.6 - air_t * (0.8 + 3.0 * set_)));
		a = inside * hatch * (0.18 + 0.42 * step(r, life)); float line = max(step(abs(w - fan + rough) * r * size, 0.075) * step(0.12, r) * step(out_, 0.97), step(abs(out_ - 0.95) * size, 0.085) * step(w, fan));
		if (set_ > 0.5 && a > 0.0) c = cold * 0.8; if (line > 0.5) { a = 0.88; c = cold; }
	} else if (lane < 0.5) {
		float r = length(p) + (vnoise(p * 4.0 + 7.0) - 0.5) * 0.07; float grow = mix(0.25, 0.86, life);
		a = r < grow ? 0.72 : 0.0; float rim = smoothstep(0.05, 0.025, abs(r - 0.93)) * step(0.20, vnoise(vec2(atan(p.y, p.x) * 5.0, 1.0))); if (rim > 0.1) { a = 0.95 * rim; c = cold; }
	} else {
		float along = UV.y * size; float side = abs(p.x) + (vnoise(vec2(along * 2.2, 4.0)) - 0.5) * 0.12; float ends = smoothstep(0.0, 0.10, UV.y) * (1.0 - smoothstep(0.88, 1.0, UV.y));
		float hatch = step(0.56, fract(along * 1.15 - abs(p.x) * 0.75 - air_t * (1.0 + 3.0 * set_))); float filled = step(UV.y, life);
		if (side < 0.80) a = (0.20 + 0.42 * filled) * hatch; if (abs(side - 0.90) < 0.055) { a = 0.85; c = cold; }
		if (set_ > 0.5 && side < 0.80 && hatch > 0.5) c = cold * 0.8; a *= ends;
	}
	if (a < 0.02) discard;
	ALBEDO = c; ALPHA = a * smoothstep(0.0, 0.10, life + set_);
}
