shader_type canvas_item;
// Vignette and paper tooth, as everywhere else, and for the length of one blow the whole picture turns to ink on paper.
uniform sampler2D screen : hint_screen_texture, filter_linear;
uniform float hurt = 0.0; uniform float panel = 0.0; uniform float hush = 0.0; uniform float low = 0.0;
float h(vec2 p) { return fract(sin(dot(p, vec2(12.98, 78.23))) * 43758.5); }
void fragment() {
	vec2 q = (UV - 0.5) * vec2(1.0, 0.92); vec3 s = texture(screen, SCREEN_UV).rgb; float l = dot(s, vec3(0.30, 0.55, 0.15));
	vec3 paper = vec3(0.93, 0.86, 0.72); vec3 ink = vec3(0.055, 0.050, 0.048); float warm = smoothstep(0.10, 0.26, s.r - s.b) * smoothstep(0.28, 0.5, s.r);
	vec3 two = mix(ink, paper, smoothstep(0.155, 0.185, l)); two = mix(two, vec3(0.80, 0.24, 0.12), warm * step(0.155, l)); s = mix(s, two, panel);
	s = mix(s, mix(vec3(l) * vec3(0.80, 0.92, 1.06), s, 0.55), hush);                // held breath: the colour drains
	s = mix(s, vec3(l) * vec3(1.25, 0.72, 0.66), low * 0.32);
	float v = smoothstep(0.36, 0.72, length(q)) * (0.62 + 0.25 * hush + 0.25 * low); s = mix(s, mix(vec3(0.03), vec3(0.42, 0.03, 0.03), max(hurt * 0.8, low * 0.45)), max(v, hurt * smoothstep(0.25, 0.6, length(q)) * 0.7) * (1.0 - panel * 0.8));
	COLOR = vec4(s + (h(floor(FRAGCOORD.xy * 0.5)) - 0.5) * 0.030, 1.0);
}
