shader_type spatial;
// A small light of its own for something worth picking up. star 0: a warm pool on the ground under it. star 1: a glint with four points.
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never;
uniform float star = 0.0;
void fragment() {
	vec2 p = (UV - 0.5) * 2.0; float r = length(p); float a;
	if (star < 0.5) a = 0.16 * step(r, 0.62) + 0.55 * (1.0 - smoothstep(0.10, 1.0, r));
	else { float x = abs(p.x); float y = abs(p.y); a = max(1.0 - smoothstep(0.0, 0.16, x * 1.6 + pow(y, 0.7) * 0.16 + 0.02), 1.0 - smoothstep(0.0, 0.16, y * 1.6 + pow(x, 0.7) * 0.16 + 0.02)); a = max(a, 1.0 - smoothstep(0.10, 0.26, r)); }
	a *= COLOR.a; if (a < 0.004) discard;
	ALBEDO = COLOR.rgb * a; ALPHA = 1.0;
}
