shader_type spatial;
// A glint with four points: something small worth picking up catches the light now and then.
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never;
void fragment() {
	vec2 p = (UV - 0.5) * 2.0; float r = length(p); float x = abs(p.x); float y = abs(p.y);
	float a = max(1.0 - smoothstep(0.0, 0.16, x * 1.6 + pow(y, 0.7) * 0.16 + 0.02), 1.0 - smoothstep(0.0, 0.16, y * 1.6 + pow(x, 0.7) * 0.16 + 0.02)); a = max(a, 1.0 - smoothstep(0.10, 0.26, r));
	a *= COLOR.a; if (a < 0.004) discard;
	ALBEDO = COLOR.rgb * a; ALPHA = 1.0;
}
