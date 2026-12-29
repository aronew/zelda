shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_test_disabled;
uniform vec4 tint : source_color = vec4(0.62, 0.93, 0.90, 1.0);
uniform float life = 0.5;
float hash(float n) { return fract(sin(n * 91.7) * 43758.5); }
void fragment() {
	float u = UV.x, v = UV.y;                       // u along the sweep, v 0 inner .. 1 outer
	float head = clamp(life * 2.6, 0.0, 1.0), tail = clamp(life * 1.7 - 0.62, 0.0, 1.05);
	float s = (u - tail) / max(head - tail, 0.001);
	if (s < 0.0 || s > 1.0) discard;
	float body = pow(s, 1.25) * pow(max(1.0 - s, 0.0), 0.95) * 4.2;     // thin tail, belly near the head
	float edge = 1.0 - body;
	if (v < edge) discard;
	float q = (v - edge) / max(body, 0.001);                            // 0 inner rim .. 1 outer rim
	float lane = floor(q * 7.0); float dry = hash(lane + 3.0) * 0.55;   // inner bristles run out first
	if (q < 0.62 && s < 0.30 + dry) discard;
	vec3 c = mix(tint.rgb * 0.80, tint.rgb, step(0.30, q)); c = mix(c, mix(tint.rgb, vec3(1.0), 0.42) * 1.04, smoothstep(0.52, 0.60, q));
	ALBEDO = c; ALPHA = 0.95 * (1.0 - smoothstep(0.72, 1.0, life));
}
