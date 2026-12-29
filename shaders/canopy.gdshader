shader_type spatial;
// The unseen cut-out that throws the tree's shadow. UV.x: how far out on a branch.
render_mode cull_disabled;
#include "air.gdshaderinc"
void vertex() {
	float t = twos(); vec2 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz; float g = gust_at(w);
	VERTEX.x += (sin(t * 1.1 + UV.y) * 0.05 + sin(t * 2.7 + UV.y * 2.3) * 0.025 + g * (0.22 + 0.10 * sin(t * 9.0 + UV.y * 3.0))) * UV.x;
	VERTEX.z += (sin(t * 0.8 + UV.y * 1.7) * 0.05 + g * 0.08) * UV.x;
}
void fragment() { ALBEDO = vec3(0.0); }
