shader_type canvas_item;
// A brushed strip of dark behind words.
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void fragment() {
	float e = min(UV.x, 1.0 - UV.x) * 5.0 + (n(vec2(UV.x * 4.0, UV.y * 26.0)) - 0.5) * 0.7; float v = min(UV.y, 1.0 - UV.y) * 5.0 + (n(vec2(UV.x * 9.0, UV.y * 3.0)) - 0.5) * 0.5;
	COLOR = vec4(0.05, 0.045, 0.042, 0.72 * COLOR.a * smoothstep(0.0, 0.8, e) * smoothstep(0.0, 0.5, v));
}
