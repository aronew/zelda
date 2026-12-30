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
// 0 at the level you walk on, 1 where stone is lost in the mist below
float sunk(float y) { return 1.0 - smoothstep(-7.2, -0.7, y); }
// 1 in the middle of the lit part, falling to night around it; edges stay brushy.
float daylight(vec3 w) {
	vec2 q = (w.xz - day_zone.xy) / day_zone.zw;
	float d = length(q) + (vnoise(w.xz * 1.3) - 0.5) * 0.10 - max(w.y, 0.0) * 0.012;
	// now and then a cloud drifts over, cut out like a wash of darker paint
	vec2 c = (w.xz - WIND * air_t * 0.75) * 0.17; float cloud = vnoise(c) * 0.72 + vnoise(c * 3.1 + 5.0) * 0.28;
	return clamp(1.0 - smoothstep(0.50, 1.12, d) * 0.90, 0.0, 1.0) * (1.0 - 0.17 * air_gust.w * smoothstep(0.575, 0.60, cloud));
}
