// Shared look: palette constants and world darkness.
// The Compatibility renderer takes ALBEDO/EMISSION as sRGB and crushes anything below ~0.05,
// so palette values go in untouched and "black" ink sits just above that floor.
global uniform vec3 night_col;     // what the dark is made of here
global uniform vec3 mist_col;      // what fills the drop here
#define NIGHT night_col
#define MIST mist_col
const vec3 INK = vec3(0.072, 0.066, 0.062);

float vhash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vnoise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(vhash(i), vhash(i + vec2(1, 0)), f.x), mix(vhash(i + vec2(0, 1)), vhash(i + vec2(1, 1)), f.x), f.y);
}
#include "air.gdshaderinc"
global uniform vec4 day_zone;     // middle x, z and radii of the lit part: fixed in the courtyard, moves with the camera in big areas
global uniform vec2 deep_zone;    // between which heights stone goes under in what fills the drop: mist takes it slowly, fire at once
// 0 at the level you walk on, 1 where stone is lost in the mist below
float sunk(float y) { return 1.0 - smoothstep(deep_zone.x, deep_zone.y, y); }
// 1 in the middle of the lit part, falling to night around it; edges stay brushy.
float daylight(vec3 w) {
	vec2 q = (w.xz - day_zone.xy) / day_zone.zw;
	float d = length(q) + (vnoise(w.xz * 1.3) - 0.5) * 0.10 - max(w.y, 0.0) * 0.012;
	// now and then a cloud drifts over, cut out like a wash of darker paint
	vec2 c = (w.xz - WIND * air_t * 0.75) * 0.17; float cloud = vnoise(c) * 0.72 + vnoise(c * 3.1 + 5.0) * 0.28;
	return clamp(1.0 - smoothstep(0.50, 1.12, d) * 0.90, 0.0, 1.0) * (1.0 - 0.17 * air_gust.w * smoothstep(0.575, 0.60, cloud));
}
// Smoke that stands at the back of a place: red where the fire is under it, dark further off. Whatever is in it loses its colour and its lines. smoke_zone: z where it begins, how deep until nothing is left, how thick (0: there is none here).
global uniform vec4 smoke_zone;
global uniform vec3 smoke_near;
global uniform vec3 smoke_far;
vec4 smoke(vec3 w) {
	if (smoke_zone.z <= 0.0) return vec4(0.0);
	float d = (smoke_zone.x - w.z) / smoke_zone.y; if (d < -0.4) return vec4(0.0);
	vec2 q = vec2(w.x * 0.15 - air_t * 0.09, w.z * 0.13 - w.y * 0.22 + air_t * 0.07); float n = vnoise(q) * 0.60 + vnoise(q * 2.7 + 7.0) * 0.28 + vnoise(q * 6.1) * 0.12;
	d += (n - 0.5) * 0.75 * smoothstep(-0.4, 0.3, d);
	return vec4(mix(smoke_near, smoke_far, smoothstep(0.42, 1.10, d + (n - 0.5) * 0.7)), smoothstep(0.0, 1.0, d) * smoke_zone.z);
}
