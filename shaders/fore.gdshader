shader_type spatial;
// Black shapes between the camera and the world. They always leave a clearing around the hero; over a secret the clearing grows.
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, depth_test_disabled;
#include "common.gdshaderinc"
global uniform vec3 hero_pos;
uniform sampler2D art : source_color, filter_linear, repeat_disable;
uniform float open = 0.0;         // 0 shut, 1 everything under it shown
uniform float clearing = 0.17;    // radius that is always clear, in screen heights
uniform float faint = 0.10;       // what is left inside that clearing
uniform float dim = 1.0;          // fades the whole layer while you fight
uniform vec3 root = vec3(0.0);     // where it comes from; once that would show on screen, the piece has gone
uniform float foot = 0.0;         // where it grows from: 0 the left, 1 below, 2 nowhere, 3 it hangs from above
varying vec4 clip; varying flat vec2 hero_at; varying flat float gale; varying flat float there;
void vertex() {
	gale = gust_at(MODEL_MATRIX[3].xz); vec4 h = PROJECTION_MATRIX * VIEW_MATRIX * vec4(hero_pos + vec3(0.0, 0.7, 0.0), 1.0); hero_at = h.xy / h.w; clip = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	// by hand, because the compatibility renderer draws upside down
	vec4 q = MODELVIEW_MATRIX * vec4(root, 1.0); vec2 e = q.xy * abs(vec2(PROJECTION_MATRIX[0][0], PROJECTION_MATRIX[1][1])) / -q.z; there = foot > 2.5 ? smoothstep(0.72, 0.98, e.y) : foot > 1.5 ? 1.0 : (foot > 0.5 ? smoothstep(-0.70, -0.98, e.y) : smoothstep(0.66, 0.96, max(abs(e.x), abs(e.y))));
}
void fragment() {
	vec2 uv = UV; float t = twos(); float far = foot < 0.5 ? uv.x : (foot < 1.5 ? 1.0 - uv.y : length(uv - 0.5) * 1.2); far *= far;
	uv += vec2(sin(t * 1.3 + uv.y * 5.0) * 0.006 + (foot > 0.5 ? -gale * 0.030 : 0.0), sin(t * 1.7 + uv.x * 6.0) * 0.008 - (foot < 0.5 ? gale * (0.020 + 0.008 * sin(t * 9.0 + uv.x * 9.0)) : 0.0)) * far;
	if (foot > 2.5) { uv = UV; uv.x += (sin(t * 1.15) * 0.050 + sin(t * 0.7 + 2.0) * 0.030 - gale * 0.10) * uv.y * uv.y; }
	vec4 c = uv.x < 0.0 || uv.x > 1.0 ? vec4(0.0) : texture(art, uv);
	vec2 p = (clip.xy / clip.w - hero_at) * vec2(VIEWPORT_SIZE.x / VIEWPORT_SIZE.y, 1.0) * 0.5;
	float r = length(p) + (vnoise(p * 17.0) - 0.5) * 0.075 + (vnoise(p * 48.0 + 4.0) - 0.5) * 0.030; float hole = mix(clearing, 1.45, open * open);
	float a = mix(faint * (1.0 - open), 1.0, smoothstep(hole - 0.012, hole + 0.012, r));
	ALBEDO = max(c.rgb, vec3(0.045)); ALPHA = c.a * a * dim * there;
}
