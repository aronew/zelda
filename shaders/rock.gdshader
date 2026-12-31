shader_type spatial;
render_mode specular_disabled, cull_back, ambient_light_disabled;
// Stone, bone and iron with the light already painted on (art/blender/hellkit.py). What is added here is the hand of the brush, the shadow of whatever moves, a breath of the fire, and the smoke.
#include "common.gdshaderinc"
uniform sampler2D ground : filter_linear_mipmap, repeat_disable;     // the floor is one big picture
uniform vec2 size = vec2(88.0, 80.0);
uniform float paved = 0.0;
uniform float gloom = 0.0;                // how much darker than painted, most of all where your light does not reach
varying vec3 wp; varying vec3 at; varying vec3 wn; varying vec4 fog;
void vertex() { at = VERTEX; wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = mat3(MODEL_MATRIX) * NORMAL; fog = smoke(wp); }
void fragment() {
	vec3 a = abs(wn); vec2 p = a.y > 0.55 ? at.xz : a.x > a.z ? at.zy : at.xy; bool up = a.y > 0.55;
	float hand = vnoise(p * (up ? vec2(2.2, 3.4) : vec2(4.6, 1.5))) * 0.50 + vnoise(p * (up ? vec2(7.0, 11.0) : vec2(15.0, 4.0)) + 5.0) * 0.30 + vnoise(p * 1.1 + 11.0) * 0.20;
	vec3 c = paved > 0.5 ? texture(ground, at.xz / size).rgb * (0.965 + 0.07 * hand) : COLOR.rgb * (0.86 + 0.28 * hand);
	c *= mix(0.60 - 0.38 * gloom, 1.0 - 0.24 * gloom, daylight(wp)) * (0.985 + 0.03 * vhash(floor(p * 60.0)));
	ALBEDO = c * (1.0 - fog.a); ROUGHNESS = 1.0; EMISSION = mix(c * 0.56, fog.rgb, fog.a);
}
void light() {
	if (LIGHT_IS_DIRECTIONAL) DIFFUSE_LIGHT += vec3(0.44 * mix(1.0, smoothstep(0.40, 0.60, ATTENUATION), smoothstep(0.10, 0.35, dot(NORMAL, LIGHT))));
	else DIFFUSE_LIGHT += LIGHT_COLOR / PI * ATTENUATION * clamp(dot(NORMAL, LIGHT) * 0.7 + 0.3, 0.0, 1.0);
}
