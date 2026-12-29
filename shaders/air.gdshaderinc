// One wind for everything. scripts/air.gd owns these values and has the same gust_at() for things moved on the CPU.
global uniform float air_t;       // game clock: stands still during hit-stop
global uniform vec4 air_gust;     // front position along WIND, width, strength, cloud amount
global uniform vec4 air_ring;     // x, z, age, strength of the shock a kill sends through the plants
const vec2 WIND = vec2(0.940, 0.341);
float twos() { return floor(air_t * 12.0) / 12.0; }      // plants are drawn twelve times a second
float gust_at(vec2 p) {
	float d = (air_gust.x - dot(p, WIND)) / air_gust.y;
	return air_gust.z * smoothstep(-0.25, 0.35, d) * (1.0 - smoothstep(0.6, 2.2, d));
}
vec2 ring_push(vec2 p) {
	vec2 d = p - air_ring.xy; float l = length(d);
	return d / max(l, 0.05) * air_ring.w * exp(-pow((l - air_ring.z * 9.0) * 1.6, 2.0)) * max(1.0 - air_ring.z * 1.4, 0.0);
}
// Trees: nothing at the foot, most at the tips.
uniform float tree_bend = 0.0;
vec3 lean(vec3 w) { float k = tree_bend * pow(max(w.y - 0.8, 0.0), 1.5); float t = twos(); float g = gust_at(w.xz); w.x += k * (0.012 * sin(t * 1.3 + w.y) + g * (0.055 + 0.018 * sin(t * 8.0 + w.x * 2.0))); w.z += k * g * 0.02; return w; }
