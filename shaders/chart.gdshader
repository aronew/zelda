shader_type canvas_item;
// The chart of a place, inked in where it has been seen.
uniform sampler2D sheet : filter_linear_mipmap; uniform sampler2D seen : filter_linear; uniform vec2 mid = vec2(0.5); uniform vec2 wide = vec2(1.0); uniform float round_window = 1.0;
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void fragment() {
	vec2 q = mid + (UV - 0.5) * wide; vec4 c = texture(sheet, q); float s = texture(seen, q).r; bool inside = all(greaterThan(q, vec2(0.0))) && all(lessThan(q, vec2(1.0)));
	float a = inside ? c.a * smoothstep(0.30, 0.55, s + (n(q * 260.0) - 0.5) * 0.35) : 0.0;
	if (round_window > 0.5) {
		float r = length(UV - 0.5) * 2.0; float edge = 0.955 + (n(UV * 13.0) - 0.5) * 0.05; float wash = smoothstep(edge, edge - 0.10, r) * 0.42;
		a *= smoothstep(edge, edge - 0.06, r); COLOR = vec4(mix(vec3(0.05, 0.045, 0.042), c.rgb, a), max(a, wash));
	} else COLOR = vec4(c.rgb, a);
}
