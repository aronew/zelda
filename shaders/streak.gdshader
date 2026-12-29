shader_type spatial;
// A line of wind, drawn as one quick brush stroke.
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
uniform float life = 0.5;
void fragment() {
	float head = life * 1.7, tail = life * 1.7 - 0.62; float s = (UV.x - tail) / 0.62;
	if (s < 0.0 || s > 1.0 || abs(UV.y - 0.5) * 2.0 > sin(s * PI)) discard;
	ALBEDO = vec3(0.90, 0.86, 0.74); ALPHA = 0.42;
}
