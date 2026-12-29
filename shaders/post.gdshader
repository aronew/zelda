shader_type canvas_item;
// Vignette and paper tooth laid over the finished picture.
uniform float hurt = 0.0;
float h(vec2 p) { return fract(sin(dot(p, vec2(12.98, 78.23))) * 43758.5); }
void fragment() {
	vec2 q = (UV - 0.5) * vec2(1.0, 0.92);
	float v = smoothstep(0.36, 0.72, length(q)) * 0.62;
	float g = (h(floor(FRAGCOORD.xy * 0.5)) - 0.5) * 0.035;
	vec3 c = mix(vec3(0.03), vec3(0.42, 0.03, 0.03), hurt * 0.8);
	float a = max(v, hurt * smoothstep(0.25, 0.6, length(q)) * 0.7);
	COLOR = vec4(g > 0.0 && a < 0.02 ? vec3(1.0) : c, clamp(a + (a < 0.02 ? abs(g) : g), 0.0, 1.0));
}
